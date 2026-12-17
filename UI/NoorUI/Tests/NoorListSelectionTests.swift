import UIKit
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

    func test_menuRow_isTheOneSelectedRowWithoutItsOwnMenu() {
        var edited = false
        let rows: [AnyHashable: NoorListRowActions] = [
            "a": NoorListRowActions(edit: { edited = true }),
            "b": NoorListRowActions(edit: {}, hasOwnMenu: true),
        ]

        NoorListSelection.menuRow(for: ["a"], in: rows)?.edit?()

        XCTAssertTrue(edited)
        XCTAssertNil(NoorListSelection.menuRow(for: ["b"], in: rows))
        XCTAssertNil(NoorListSelection.menuRow(for: ["a", "b"], in: rows))
        XCTAssertNil(NoorListSelection.menuRow(for: [], in: rows))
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
        registry.setDelete(NoorListActionBox {}, for: "a")
        registry.setOpen(NoorListActionBox {}, for: "a", token: token)
        registry.setOpen(NoorListActionBox {}, for: "b", token: token)

        XCTAssertNotNil(registry.rows["a"]?.delete)
        XCTAssertNotNil(registry.rows["a"]?.open)
        XCTAssertNil(registry.rows["b"]?.delete)
    }

    func test_registry_usesTheRowsLatestActions() {
        // A row's item can change in place, like a translation after an upgrade, so its closures change too.
        var ran: [String] = []
        let registry = NoorListRowRegistry()
        let delete = NoorListActionBox { ran.append("old delete") }
        let open = NoorListActionBox { ran.append("old open") }
        registry.setDelete(delete, for: "a")
        registry.setOpen(open, for: "a", token: UUID())

        delete.action = { ran.append("new delete") }
        open.action = { ran.append("new open") }
        registry.rows["a"]?.delete?()
        registry.rows["a"]?.open?()

        XCTAssertEqual(ran, ["new delete", "new open"])
    }

    func test_registry_keepsTheRowThatArrivedAfterAnotherWithTheSameID() {
        // A row can appear in its new place before its old one leaves.
        let registry = NoorListRowRegistry()
        let oldRow = UUID()
        let newRow = UUID()
        registry.setOpen(NoorListActionBox {}, for: "a", token: oldRow)
        registry.setOpen(NoorListActionBox {}, for: "a", token: newRow)

        registry.removeOpen(for: "a", token: oldRow)

        XCTAssertNotNil(registry.rows["a"]?.open)
    }

    func test_textEditing_startsFromTheCurrentFirstResponder() {
        let observer = NoorListTextEditingObserver(center: NotificationCenter(), isEditingText: { true })

        XCTAssertTrue(observer.isEditing)
    }

    func test_textEditing_rereadsTheFirstResponderOnEachNotification() async {
        let center = NotificationCenter()
        var isEditingText = true
        let observer = NoorListTextEditingObserver(center: center, isEditingText: { isEditingText })

        // Another field ending doesn't end editing while a field is still first responder.
        center.post(name: UITextField.textDidEndEditingNotification, object: nil)
        await drainMainQueue()
        XCTAssertTrue(observer.isEditing)

        isEditingText = false
        center.post(name: UITextView.textDidEndEditingNotification, object: nil)
        await drainMainQueue()
        XCTAssertFalse(observer.isEditing)
    }

    func test_deleteKey_isBlockedWhileTheListsControllerPresentsAnother() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 600))
        let controller = UIViewController()
        let navigation = UINavigationController(rootViewController: controller)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        let listView = UIView()
        controller.view.addSubview(listView)
        let host = NoorListHost()
        host.view = listView
        XCTAssertFalse(host.isCoveredByPresentation)

        navigation.present(UIViewController(), animated: false)

        XCTAssertTrue(host.isCoveredByPresentation)
        navigation.dismiss(animated: false)
        window.isHidden = true
    }

    // MARK: Private

    private func drainMainQueue() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
    }
}
