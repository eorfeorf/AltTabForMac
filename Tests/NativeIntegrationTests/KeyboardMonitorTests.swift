import XCTest
import CoreGraphics
import SwitcherCore
@testable import AltTabForMac

final class KeyboardMonitorTests: XCTestCase {
    @MainActor
    func testCommandTabIsFilteredAndCommandReleaseDispatchesCommit() async throws {
        let monitor = KeyboardMonitor()
        let commands = expectation(description: "Begin and release are delivered in order")
        commands.expectedFulfillmentCount = 2
        var received: [SwitcherCommand] = []
        monitor.onCommand = { action in received.append(action); commands.fulfill() }
        let event = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 48, keyDown: true))
        event.flags = .maskCommand
        XCTAssertNil(monitor.process(type: .keyDown, event: event), "Suppress the native switcher")
        XCTAssertNil(monitor.process(type: .keyUp, event: event), "Suppress the corresponding Tab key-up")
        XCTAssertNotNil(monitor.process(type: .flagsChanged, event: event))
        event.flags = []
        XCTAssertNotNil(monitor.process(type: .flagsChanged, event: event), "Forward modifier state to avoid stuck Command")
        await fulfillment(of: [commands], timeout: 2)
        XCTAssertEqual(received, [.begin(backwards: false, sticky: false), .releaseModifier])
    }

    @MainActor
    func testOptOutRestoresNativeCommandTabAndKeepsOptionTab() throws {
        let monitor = KeyboardMonitor()
        monitor.replaceCommandTab = false
        let event = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 48, keyDown: true))
        event.flags = .maskCommand
        XCTAssertNotNil(monitor.process(type: .keyDown, event: event))
        XCTAssertNotNil(monitor.process(type: .keyUp, event: event))
        event.flags = .maskAlternate
        XCTAssertNil(monitor.process(type: .keyDown, event: event))
        XCTAssertNil(monitor.process(type: .keyUp, event: event))
    }

    @MainActor
    func testChangingPreferenceCancelsAnActiveCommandSessionWithoutLeakingKeyUp() throws {
        let monitor = KeyboardMonitor()
        let event = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 48, keyDown: true))
        event.flags = .maskCommand
        XCTAssertNil(monitor.process(type: .keyDown, event: event))
        monitor.replaceCommandTab = false
        XCTAssertNil(monitor.process(type: .keyUp, event: event))
        XCTAssertNotNil(monitor.process(type: .keyDown, event: event))
        XCTAssertNotNil(monitor.process(type: .keyUp, event: event))
    }
}
