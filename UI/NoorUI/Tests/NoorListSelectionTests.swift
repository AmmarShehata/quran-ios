import XCTest
@testable import NoorUI

@MainActor
final class NoorListSelectionTests: XCTestCase {
    func test_deleteSelection_ignoresRowsWithoutDelete() {
        let rows: [AnyHashable: NoorListRowActions] = [
            "a": NoorListRowActions(delete: {}),
            "b": NoorListRowActions(delete: nil),
        ]

        XCTAssertEqual(NoorListSelection.deletions(for: ["a", "b"], in: rows).count, 1)
    }

    func test_deleteSelection_skipsRowsAlreadyDeleting() {
        // A row being deleted reports no delete until it leaves the list.
        let rows: [AnyHashable: NoorListRowActions] = ["a": NoorListRowActions(delete: nil)]

        XCTAssertTrue(NoorListSelection.deletions(for: ["a"], in: rows).isEmpty)
    }

    func test_deleteSelection_ignoresUnknownIDs() {
        let rows: [AnyHashable: NoorListRowActions] = ["a": NoorListRowActions(delete: {})]

        XCTAssertTrue(NoorListSelection.deletions(for: ["gone"], in: rows).isEmpty)
    }

    func test_deleteSelection_runsEachSelectedRowsDelete() {
        var deleted: [String] = []
        let rows: [AnyHashable: NoorListRowActions] = [
            "a": NoorListRowActions(delete: { deleted.append("a") }),
            "b": NoorListRowActions(delete: { deleted.append("b") }),
            "c": NoorListRowActions(delete: { deleted.append("c") }),
        ]

        NoorListSelection.deletions(for: ["a", "c"], in: rows).forEach { $0() }

        XCTAssertEqual(deleted.sorted(), ["a", "c"])
    }

    func test_open_needsExactlyOneSelectedRow() {
        let rows: [AnyHashable: NoorListRowActions] = [
            "a": NoorListRowActions(open: {}),
            "b": NoorListRowActions(open: {}),
        ]

        XCTAssertNotNil(NoorListSelection.open(for: ["a"], in: rows))
        XCTAssertNil(NoorListSelection.open(for: ["a", "b"], in: rows))
        XCTAssertNil(NoorListSelection.open(for: [], in: rows))
    }

    func test_menuDeletions_leaveRowsWithTheirOwnMenuToIt() {
        let rows: [AnyHashable: NoorListRowActions] = [
            "a": NoorListRowActions(delete: {}),
            "b": NoorListRowActions(delete: {}, hasOwnMenu: true),
        ]

        XCTAssertEqual(NoorListSelection.menuDeletions(for: ["a"], in: rows).count, 1)
        XCTAssertTrue(NoorListSelection.menuDeletions(for: ["b"], in: rows).isEmpty)
        XCTAssertTrue(NoorListSelection.menuDeletions(for: ["a", "b"], in: rows).isEmpty)
    }

    func test_registry_mergesEachRowsDeleteAndOpen() {
        let registry = NoorListRowRegistry()
        let token = UUID()
        registry.setDelete({}, for: "a", token: token)
        registry.setOpen({}, for: "a", token: token)
        registry.setOpen({}, for: "b", token: token)

        XCTAssertNotNil(registry.rows["a"]?.delete)
        XCTAssertNotNil(registry.rows["a"]?.open)
        XCTAssertNil(registry.rows["b"]?.delete)

        registry.removeDelete(for: "a", token: token)
        registry.removeOpen(for: "a", token: token)
        XCTAssertNil(registry.rows["a"])
    }

    func test_registry_keepsTheRowThatArrivedAfterAnotherWithTheSameID() {
        // A translation moving between sections appears in its new section before it leaves its old one.
        let registry = NoorListRowRegistry()
        let oldRow = UUID()
        let newRow = UUID()
        registry.setDelete({}, for: "a", token: oldRow)
        registry.setDelete({}, for: "a", token: newRow)

        registry.removeDelete(for: "a", token: oldRow)

        XCTAssertNotNil(registry.rows["a"]?.delete)
    }
}
