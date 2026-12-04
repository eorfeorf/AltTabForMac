import XCTest
@testable import SwitcherCore

final class ShortcutRouterTests: XCTestCase {
    func testNormalTypingAndOptedOutCommandTabPassThrough() {
        var router = ShortcutRouter(replaceCommandTab: false)
        XCTAssertFalse(router.keyDown(code: 0, alt: false, shift: false, control: false, command: false, enabled: true).consume)
        XCTAssertFalse(router.keyDown(code: 48, alt: false, shift: false, control: false, command: true, enabled: true).consume)
        XCTAssertFalse(router.keyUp(code: 48))
    }

    func testFastAltTabReleaseBeforeUIIsPresented() {
        var router = ShortcutRouter()
        let result = router.keyDown(code: 48, alt: true, shift: false, control: false, command: false, enabled: true)
        XCTAssertEqual(result.action, .begin(backwards: false, sticky: false))
        XCTAssertTrue(result.consume)
        XCTAssertEqual(router.flagsChanged(alt: false, command: false), .releaseModifier)
        XCTAssertFalse(router.active)
        XCTAssertTrue(router.keyUp(code: 48))
        XCTAssertFalse(router.keyUp(code: 48))
    }

    func testStickyNavigationAfterAltIsReleased() {
        var router = ShortcutRouter()
        XCTAssertEqual(router.keyDown(code: 48, alt: true, shift: true, control: true, command: false, enabled: true).action,
                       .begin(backwards: true, sticky: true))
        XCTAssertNil(router.flagsChanged(alt: false, command: false))
        XCTAssertEqual(router.keyDown(code: 48, alt: false, shift: true, control: false, command: false, enabled: true).action, .step(-1))
        XCTAssertEqual(router.keyDown(code: 125, alt: false, shift: false, control: false, command: false, enabled: true).action, .row(1))
        XCTAssertEqual(router.keyDown(code: 36, alt: false, shift: false, control: false, command: false, enabled: true).action, .commit)
        XCTAssertTrue(router.keyUp(code: 36))
        XCTAssertFalse(router.active)
    }

    func testEscapeAndDisabledShortcut() {
        var router = ShortcutRouter()
        XCTAssertFalse(router.keyDown(code: 48, alt: true, shift: false, control: false, command: false, enabled: false).consume)
        _ = router.keyDown(code: 48, alt: true, shift: false, control: false, command: false, enabled: true)
        XCTAssertEqual(router.keyDown(code: 53, alt: true, shift: false, control: false, command: false, enabled: true).action, .cancel)
        XCTAssertNil(router.flagsChanged(alt: false, command: false))
        XCTAssertTrue(router.keyUp(code: 53))
        XCTAssertTrue(router.keyUp(code: 48))
    }

    func testStickySwitcherDoesNotTypeIntoBackgroundWindow() {
        var router = ShortcutRouter(replaceCommandTab: false)
        _ = router.keyDown(code: 48, alt: true, shift: false, control: true, command: false, enabled: true)
        let letter = router.keyDown(code: 0, alt: false, shift: false, control: false, command: false, enabled: true)
        XCTAssertTrue(letter.consume)
        XCTAssertNil(letter.action)
        XCTAssertTrue(router.keyUp(code: 0))
        let macSwitcher = router.keyDown(code: 48, alt: false, shift: false, control: false, command: true, enabled: true)
        XCTAssertFalse(macSwitcher.consume)
        XCTAssertEqual(macSwitcher.action, .cancel)
        XCTAssertFalse(router.active)
        XCTAssertFalse(router.keyUp(code: 48))
    }

    func testCommandTabIsCapturedByDefaultAndCommitsOnCommandRelease() {
        var router = ShortcutRouter()
        let start = router.keyDown(code: 48, alt: false, shift: false, control: false, command: true, enabled: true)
        XCTAssertTrue(start.consume, "Command+Tab must not reach the macOS switcher")
        XCTAssertEqual(start.action, .begin(backwards: false, sticky: false))
        XCTAssertNil(router.flagsChanged(alt: false, command: true), "Releasing Tab/Shift/Control must not commit")
        XCTAssertTrue(router.keyUp(code: 48))
        XCTAssertEqual(router.flagsChanged(alt: false, command: false), .releaseModifier)
        XCTAssertFalse(router.active)
        XCTAssertNil(router.flagsChanged(alt: false, command: false))
    }

    func testCommandShiftTabCyclesBackwardsWithoutStartingANewSession() {
        var router = ShortcutRouter()
        XCTAssertEqual(router.keyDown(code: 48, alt: false, shift: true, control: false, command: true, enabled: true).action,
                       .begin(backwards: true, sticky: false))
        XCTAssertTrue(router.keyUp(code: 48))
        XCTAssertEqual(router.keyDown(code: 48, alt: false, shift: false, control: false, command: true, enabled: true).action, .step(1))
        XCTAssertTrue(router.keyUp(code: 48))
        XCTAssertEqual(router.keyDown(code: 48, alt: false, shift: true, control: false, command: true, enabled: true).action, .step(-1))
    }

    func testCommandSessionDoesNotCommitOnOptionRelease() {
        var router = ShortcutRouter()
        _ = router.keyDown(code: 48, alt: true, shift: false, control: false, command: true, enabled: true)
        XCTAssertNil(router.flagsChanged(alt: false, command: true))
        XCTAssertEqual(router.flagsChanged(alt: false, command: false), .releaseModifier)
    }

    func testOptionSessionDoesNotCommitOnCommandRelease() {
        var router = ShortcutRouter()
        _ = router.keyDown(code: 48, alt: true, shift: false, control: false, command: false, enabled: true)
        XCTAssertNil(router.flagsChanged(alt: true, command: true))
        XCTAssertNil(router.flagsChanged(alt: true, command: false))
        XCTAssertEqual(router.flagsChanged(alt: false, command: true), .releaseModifier)
    }

    func testControlCommandTabStaysOpenUntilEnter() {
        var router = ShortcutRouter()
        XCTAssertEqual(router.keyDown(code: 48, alt: false, shift: false, control: true, command: true, enabled: true).action,
                       .begin(backwards: false, sticky: true))
        XCTAssertNil(router.flagsChanged(alt: false, command: false))
        XCTAssertTrue(router.active)
        XCTAssertEqual(router.keyDown(code: 48, alt: false, shift: false, control: false, command: false, enabled: true).action, .step(1))
        XCTAssertEqual(router.keyDown(code: 36, alt: false, shift: false, control: false, command: false, enabled: true).action, .commit)
        XCTAssertTrue(router.keyUp(code: 36))
        XCTAssertFalse(router.active)
    }

    func testDisabledCommandTabAndOtherMacShortcutsPassThrough() {
        var router = ShortcutRouter()
        XCTAssertFalse(router.keyDown(code: 48, alt: false, shift: false, control: false, command: true, enabled: false).consume)
        XCTAssertFalse(router.keyUp(code: 48))
        XCTAssertFalse(router.keyDown(code: 8, alt: false, shift: false, control: false, command: true, enabled: true).consume) // Command+C
        XCTAssertFalse(router.keyUp(code: 8))
    }
}
