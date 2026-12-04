import XCTest
@testable import SwitcherCore

final class SwitcherSessionTests: XCTestCase {
    func testQuickSwitchStartsWithPreviousWindowAndWraps() {
        var session = SwitcherSession()
        session.begin(count: 3)
        XCTAssertEqual(session.selectedIndex, 1)
        session.step(2)
        XCTAssertEqual(session.selectedIndex, 0)
        session.step(-1)
        XCTAssertEqual(session.releaseModifier(), 2)
        XCTAssertFalse(session.isActive)
        XCTAssertNil(session.commit())
    }

    func testReverseAndSingleWindow() {
        var session = SwitcherSession()
        session.begin(count: 5, backwards: true)
        XCTAssertEqual(session.selectedIndex, 4)
        session.begin(count: 1, backwards: true)
        XCTAssertEqual(session.releaseModifier(), 0)
        session.begin(count: 0)
        XCTAssertFalse(session.isActive)
        XCTAssertNil(session.releaseModifier())
    }

    func testStickyAndCancelNeverCommitOnAltRelease() {
        var session = SwitcherSession()
        session.begin(count: 4, sticky: true)
        XCTAssertNil(session.releaseModifier())
        XCTAssertTrue(session.isActive)
        session.select(3)
        XCTAssertEqual(session.commit(), 3)
        session.begin(count: 4)
        session.makeSticky()
        XCTAssertNil(session.releaseModifier())
        session.cancel()
        XCTAssertNil(session.commit())
    }

    func testIncompleteGridRowAndVerticalWrap() {
        var session = SwitcherSession()
        session.begin(count: 7)
        session.select(5)
        session.moveRow(1, columns: 3)
        XCTAssertEqual(session.selectedIndex, 6)
        session.moveRow(1, columns: 3)
        XCTAssertEqual(session.selectedIndex, 0)
        session.moveRow(-1, columns: 3)
        XCTAssertEqual(session.selectedIndex, 6)
    }

    func testClosingSelectedWindowKeepsSelectionValid() {
        var session = SwitcherSession()
        session.begin(count: 3, backwards: true)
        session.removeSelected()
        XCTAssertEqual(session.selectedIndex, 1)
        session.removeSelected()
        XCTAssertEqual(session.selectedIndex, 0)
        session.removeSelected()
        XCTAssertFalse(session.isActive)
        XCTAssertEqual(session.count, 0)
    }

    func testGridFitsDisplaysAndScrollsLargeWindowLists() {
        for size in [(800.0, 600.0), (1440, 900), (3840, 2160)] {
            for count in [0, 1, 2, 7, 50, 300] {
                let layout = SwitcherLayout(count: count, screenWidth: size.0, screenHeight: size.1)
                XCTAssertLessThanOrEqual(layout.width, size.0 - 90)
                XCTAssertLessThanOrEqual(layout.height, size.1 - 110)
                XCTAssertGreaterThan(layout.columns, 0)
                XCTAssertLessThanOrEqual(layout.visibleRows, layout.totalRows)
            }
        }
    }
}
