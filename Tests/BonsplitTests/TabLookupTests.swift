@testable import Bonsplit
import Observation
import XCTest

@MainActor
final class TabLookupTests: XCTestCase {
    func testNestedSnapshotAndTabQueriesKeepTheirDisplayOrder() throws {
        let controller = BonsplitController()
        let root = try XCTUnwrap(controller.focusedPaneId)
        let first = try XCTUnwrap(controller.createTab(title: "First", inPane: root))
        let right = try XCTUnwrap(controller.splitPane(root, orientation: .horizontal, dividerPosition: 0.25))
        let lower = try XCTUnwrap(controller.splitPane(right, orientation: .vertical, dividerPosition: 0.5))
        let second = try XCTUnwrap(controller.createTab(title: "Second", inPane: right))
        let third = try XCTUnwrap(controller.createTab(title: "Third", inPane: lower))
        controller.selectTab(third)
        controller.updateTab(third, title: "Last", icon: .some(nil), isDirty: true)
        XCTAssertEqual(controller.tab(third)?.title, "Last")
        XCTAssertNil(controller.tab(third)?.icon)
        XCTAssertTrue(try XCTUnwrap(controller.tab(third)?.isDirty))
        XCTAssertEqual(controller.tab(first)?.title, "First")
        XCTAssertEqual(controller.tab(second)?.title, "Second")
        controller.setContainerFrame(CGRect(x: 10, y: 20, width: 800, height: 600))
        let snapshot = controller.layoutSnapshot()
        XCTAssertEqual(controller.allPaneIds, [root, right, lower])
        XCTAssertEqual(snapshot.panes.map(\.paneId), [root, right, lower].map(\.id.uuidString))
        XCTAssertEqual(snapshot.panes.map(\.selectedTabId), [first, second, third].map(\.id.uuidString))
        let last = try XCTUnwrap(snapshot.panes.last)
        XCTAssertEqual(last.tabIds, [third.id.uuidString])
        XCTAssertEqual(last.frame.x, 210, accuracy: 1e-8)
        XCTAssertEqual(last.frame.y, 320, accuracy: 1e-8)
        XCTAssertEqual(last.frame.height, 300, accuracy: 1e-8)
        XCTAssertEqual(last.frame.width, 600, accuracy: 1e-8)
        XCTAssertEqual(snapshot.focusedPaneId, lower.id.uuidString)
        XCTAssertTrue(controller.closeTab(third))
        XCTAssertNil(controller.tab(third))
    }

    func testExplicitTitleRefreshStillInvalidatesAccessories() throws {
        let controller = BonsplitController()
        let id = try XCTUnwrap(controller.createTab(title: "Same"))
        let invalidation = expectation(description: "Host accessory refresh")
        withObservationTracking {
            _ = controller.tab(id)
        } onChange: {
            invalidation.fulfill()
        }
        controller.updateTab(id, title: "Same")
        wait(for: [invalidation], timeout: 0.2)
    }
}
