import XCTest
import CoreGraphics
@testable import AltTabForMac

@MainActor
private final class FakeKeyboardTap: KeyboardTapBackend {
    var isValid = true
    var isEnabled = true
    var canEnable = true
    var eventMask: CGEventMask? = NativeKeyboardTap.requiredMask
    var stopped = false
    func enable() { if isValid && canEnable { isEnabled = true } }
    func stop() { stopped = true; isValid = false; isEnabled = false }
}

final class KeyboardRecoveryTests: XCTestCase {
    @MainActor
    func testHealthyTapIsReused() {
        let tap = FakeKeyboardTap()
        var creations = 0
        let monitor = KeyboardMonitor { _, _ in creations += 1; return tap }
        XCTAssertTrue(monitor.start())
        XCTAssertTrue(monitor.start())
        XCTAssertEqual(creations, 1)
        XCTAssertFalse(tap.stopped)
        monitor.stop()
    }

    @MainActor
    func testDeadHandleIsReplacedRatherThanRetriedForever() {
        let dead = FakeKeyboardTap(), replacement = FakeKeyboardTap()
        var creations = 0
        let monitor = KeyboardMonitor { _, _ in creations += 1; return creations == 1 ? dead : replacement }
        XCTAssertTrue(monitor.start())
        dead.isValid = false
        XCTAssertFalse(monitor.isRunning)
        XCTAssertTrue(monitor.start())
        XCTAssertTrue(dead.stopped)
        XCTAssertEqual(creations, 2)
        XCTAssertTrue(monitor.isRunning)
        monitor.stop()
    }

    @MainActor
    func testDisabledTapThatCannotBeEnabledIsRecreated() {
        let disabled = FakeKeyboardTap(), replacement = FakeKeyboardTap()
        var creations = 0
        let monitor = KeyboardMonitor { _, _ in creations += 1; return creations == 1 ? disabled : replacement }
        XCTAssertTrue(monitor.start())
        disabled.isEnabled = false
        disabled.canEnable = false
        XCTAssertTrue(monitor.start())
        XCTAssertEqual(creations, 2)
        XCTAssertTrue(disabled.stopped)
        monitor.stop()
    }

    @MainActor
    func testFlagsOnlyPermissionDoesNotReportKeyboardAsReady() {
        let partial = FakeKeyboardTap(), replacement = FakeKeyboardTap()
        partial.eventMask = CGEventMask(1) << CGEventType.flagsChanged.rawValue
        var creations = 0
        let monitor = KeyboardMonitor { _, _ in creations += 1; return creations == 1 ? partial : replacement }
        XCTAssertFalse(monitor.start())
        XCTAssertFalse(monitor.isRunning)
        XCTAssertEqual(monitor.lastError, "keyboardEventsNotGranted")
        XCTAssertTrue(partial.stopped)
        XCTAssertTrue(monitor.start())
        XCTAssertNil(monitor.lastError)
        monitor.stop()
    }

    @MainActor
    func testDeniedCreationCanRecoverOnNextAttempt() {
        let replacement = FakeKeyboardTap()
        var creations = 0
        let monitor = KeyboardMonitor { _, _ in creations += 1; return creations == 1 ? nil : replacement }
        XCTAssertFalse(monitor.start())
        XCTAssertEqual(monitor.lastError, "eventTapCreationDenied")
        XCTAssertTrue(monitor.start())
        monitor.stop()
    }

    @MainActor
    func testReconnectPreservesPreferencesAndDropsStaleKeyState() throws {
        let monitor = KeyboardMonitor { _, _ in FakeKeyboardTap() }
        monitor.replaceCommandTab = false
        XCTAssertTrue(monitor.start())
        let tab = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 48, keyDown: true))
        tab.flags = .maskAlternate
        XCTAssertNil(monitor.process(type: .keyDown, event: tab))
        XCTAssertTrue(monitor.reconnect())
        XCTAssertFalse(monitor.replaceCommandTab)
        XCTAssertEqual(monitor.recoveryCount, 1)
        tab.flags = .maskCommand
        XCTAssertNotNil(monitor.process(type: .keyDown, event: tab))
        XCTAssertNotNil(monitor.process(type: .keyUp, event: tab))
        monitor.stop()
    }

    @MainActor
    func testManualWindowListDoesNotPretendARealShortcutWasReceived() {
        let monitor = KeyboardMonitor()
        var opened = false
        monitor.onCommand = { if case .begin(backwards: false, sticky: true) = $0 { opened = true } }
        monitor.openManually()
        XCTAssertTrue(opened)
        XCTAssertEqual(monitor.receivedShortcutCount, 0)
        monitor.cancelSession()
    }
}
