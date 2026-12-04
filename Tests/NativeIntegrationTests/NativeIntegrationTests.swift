import XCTest
import AppKit
import ApplicationServices
@testable import AltTabForMac

final class NativeIntegrationTests: XCTestCase {
    @MainActor
    func testNativeKeyboardTapRegistersAllEventsAndReconnects() throws {
        guard ProcessInfo.processInfo.environment["ALTTAB_RUN_NATIVE_TESTS"] == "1", AXIsProcessTrusted() else {
            throw XCTSkip("Opt-in native test needs Accessibility permission")
        }
        let monitor = KeyboardMonitor()
        defer { monitor.stop() }
        XCTAssertTrue(monitor.start())
        let mask = try XCTUnwrap(monitor.eventMask)
        XCTAssertEqual(mask & NativeKeyboardTap.requiredMask, NativeKeyboardTap.requiredMask)
        XCTAssertTrue(monitor.reconnect())
        XCTAssertTrue(monitor.isRunning)
    }

    @MainActor
    func testCatalogFocusRestoreCloseAndPreviewOnDisposableWindows() async throws {
        guard ProcessInfo.processInfo.environment["ALTTAB_RUN_NATIVE_TESTS"] == "1" else {
            throw XCTSkip("Opt in with scripts/test-native.sh; requires a logged-in Mac and OS permissions.")
        }
        guard AXIsProcessTrusted(), CGPreflightScreenCaptureAccess() else {
            throw XCTSkip("The test runner needs Accessibility and Screen Recording permissions.")
        }
        let executable = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("build/AltTabWindowFixture")
        let fixture = Process()
        fixture.executableURL = executable
        try fixture.run()
        defer { fixture.terminate() }

        let catalog = WindowCatalog()
        let previews = ThumbnailService()
        defer { catalog.stop(); previews.stop() }
        catalog.start()
        var records: [WindowRecord] = []
        for _ in 0..<80 {
            catalog.refresh()
            records = catalog.windows.filter { $0.pid == fixture.processIdentifier }
            if records.count == 2 { break }
            try await Task.sleep(for: .milliseconds(150))
        }
        XCTAssertEqual(records.count, 2, "Both individual windows must be enumerated")
        let a = try XCTUnwrap(records.first { $0.title == "AltTabForMac QA A" })
        let b = try XCTUnwrap(records.first { $0.title == "AltTabForMac QA B" })
        XCTAssertNotEqual(a.id, b.id)
        XCTAssertNotNil(a.windowID)
        XCTAssertNotNil(b.windowID)

        let focused = await withCheckedContinuation { continuation in
            catalog.activate(a) { continuation.resume(returning: $0) }
        }
        XCTAssertTrue(focused)
        try await Task.sleep(for: .milliseconds(350))
        let application = AXUIElementCreateApplication(fixture.processIdentifier)
        let focusedElement = try XCTUnwrap(axValue(application, kAXFocusedWindowAttribute))
        XCTAssertTrue(CFEqual(focusedElement, a.element))

        let element = try XCTUnwrap(a.element)
        XCTAssertEqual(AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanTrue), .success)
        try await Task.sleep(for: .milliseconds(250))
        XCTAssertEqual(axValue(element, kAXMinimizedAttribute) as? Bool, true)
        let restored = await withCheckedContinuation { continuation in
            catalog.activate(a) { continuation.resume(returning: $0) }
        }
        XCTAssertTrue(restored)
        try await Task.sleep(for: .milliseconds(350))
        XCTAssertEqual(axValue(element, kAXMinimizedAttribute) as? Bool, false)

        let captured = expectation(description: "ScreenCaptureKit returns a real window thumbnail")
        var fulfilled = false
        previews.onImage = { id, image in
            if id == a.id && !fulfilled {
                XCTAssertGreaterThan(image.size.width, 0)
                fulfilled = true
                captured.fulfill()
            }
        }
        previews.start(windows: [a, b])
        await fulfillment(of: [captured], timeout: 10)
        previews.stop()

        let closed = await withCheckedContinuation { continuation in
            catalog.close(b) { continuation.resume(returning: $0) }
        }
        XCTAssertTrue(closed)
        for _ in 0..<30 {
            catalog.refresh()
            if !catalog.windows.contains(where: { $0.id == b.id }) { break }
            try await Task.sleep(for: .milliseconds(150))
        }
        XCTAssertFalse(catalog.windows.contains { $0.id == b.id })
        XCTAssertTrue(catalog.windows.contains { $0.id == a.id })
        XCTAssertEqual(catalog.windows.first?.id, a.id, "Restored window should lead the MRU order")
    }
}
