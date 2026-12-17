//
//  NoorListSelection.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import Combine
import SwiftUI
import UIKit
import UIx

/// What a selected row of a Mac `NoorList` can do: Delete from the right-click menu or ⌫, and open on
/// double-click or Return. The menu also has Open and Edit Note.
struct NoorListRowActions {
    init(delete: Action? = nil, open: Action? = nil, edit: Action? = nil, hasOwnMenu: Bool = false) {
        self.delete = delete
        self.open = open
        self.edit = edit
        self.hasOwnMenu = hasOwnMenu
    }

    /// `nil` while the row can't be deleted, including while it is being deleted.
    var delete: Action?
    var open: Action?
    var edit: Action?
    /// The row shows its own right-click menu, which already has Delete, so the list adds none.
    var hasOwnMenu: Bool
}

enum NoorListSelection {
    static func deletions(for selection: Set<AnyHashable>, in rows: [AnyHashable: NoorListRowActions]) -> [Action] {
        selection.compactMap { rows[$0]?.delete }
    }

    /// The list menu's Delete, which leaves rows that show their own menu to it.
    static func menuDeletions(for selection: Set<AnyHashable>, in rows: [AnyHashable: NoorListRowActions]) -> [Action] {
        if selection.contains(where: { rows[$0]?.hasOwnMenu == true }) {
            return []
        }
        return deletions(for: selection, in: rows)
    }

    static func open(for selection: Set<AnyHashable>, in rows: [AnyHashable: NoorListRowActions]) -> Action? {
        guard selection.count == 1, let id = selection.first else {
            return nil
        }
        return rows[id]?.open
    }

    /// The one selected row, whose Open and Edit the list's menu shows, unless the row shows its own menu.
    static func menuRow(for selection: Set<AnyHashable>, in rows: [AnyHashable: NoorListRowActions]) -> NoorListRowActions? {
        guard selection.count == 1, let id = selection.first, let row = rows[id], !row.hasOwnMenu else {
            return nil
        }
        return row
    }
}

/// Holds a row's latest action, which the row updates on every render, so the list never runs a closure that
/// captured an older item.
@MainActor
final class NoorListActionBox {
    init(_ action: Action? = nil) {
        self.action = action
    }

    var action: Action?
}

/// Rows of a Mac `NoorList` register their actions here by id.
///
/// A row's delete stays registered while it is off screen, so ⌫ deletes a whole selection, even the part
/// scrolled away. Open and the own-menu mark only matter for the row under the pointer, so they leave with the
/// row. Those register with the row's own token, so a row that leaves after another row with the same id
/// arrived, such as a translation moving between sections, doesn't remove the new row's.
@MainActor
final class NoorListRowRegistry {
    // MARK: Internal

    var rows: [AnyHashable: NoorListRowActions] {
        var rows: [AnyHashable: NoorListRowActions] = [:]
        for (id, delete) in deletes {
            rows[id, default: NoorListRowActions()].delete = delete.action
        }
        for (id, open) in opens {
            rows[id, default: NoorListRowActions()].open = open.value.action
        }
        for (id, edit) in edits {
            rows[id, default: NoorListRowActions()].edit = edit.value.action
        }
        for id in ownMenus.keys {
            rows[id, default: NoorListRowActions()].hasOwnMenu = true
        }
        return rows
    }

    func setDelete(_ delete: NoorListActionBox, for id: AnyHashable) {
        deletes[id] = delete
    }

    func setOpen(_ open: NoorListActionBox, for id: AnyHashable, token: UUID) {
        opens[id] = Registration(token: token, value: open)
    }

    func removeOpen(for id: AnyHashable, token: UUID) {
        if opens[id]?.token == token {
            opens[id] = nil
        }
    }

    func setEdit(_ edit: NoorListActionBox, for id: AnyHashable, token: UUID) {
        edits[id] = Registration(token: token, value: edit)
    }

    func removeEdit(for id: AnyHashable, token: UUID) {
        if edits[id]?.token == token {
            edits[id] = nil
        }
    }

    func setHasOwnMenu(for id: AnyHashable, token: UUID) {
        ownMenus[id] = Registration(token: token, value: ())
    }

    func removeHasOwnMenu(for id: AnyHashable, token: UUID) {
        if ownMenus[id]?.token == token {
            ownMenus[id] = nil
        }
    }

    // MARK: Private

    private struct Registration<Value> {
        let token: UUID
        let value: Value
    }

    private var deletes: [AnyHashable: NoorListActionBox] = [:]
    private var opens: [AnyHashable: Registration<NoorListActionBox>] = [:]
    private var edits: [AnyHashable: Registration<NoorListActionBox>] = [:]
    private var ownMenus: [AnyHashable: Registration<Void>] = [:]
}

/// Finds the hosting view's controller, so ⌫ does nothing to the list while a sheet or popover covers it.
@MainActor
final class NoorListHost {
    weak var view: UIView?

    var isCoveredByPresentation: Bool {
        var responder = view?.next
        while let current = responder, !(current is UIViewController) {
            responder = current.next
        }
        return (responder as? UIViewController)?.isPresentingAnother ?? false
    }
}

struct NoorListHostView: UIViewRepresentable {
    let host: NoorListHost

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        host.view = view
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        host.view = view
    }
}

/// Whether a text field or text view is first responder, so ⌫ edits its text rather than deleting the selected
/// rows. It reads the first responder when it starts and after every begin or end of editing.
@MainActor
final class NoorListTextEditingObserver: ObservableObject {
    // MARK: Lifecycle

    init(
        center: NotificationCenter = .default,
        isEditingText: @escaping @MainActor () -> Bool = NoorListTextEditingObserver.firstResponderIsEditingText
    ) {
        self.isEditingText = isEditingText
        isEditing = isEditingText()
        cancellable = Publishers.MergeMany(
            center.publisher(for: UITextField.textDidBeginEditingNotification),
            center.publisher(for: UITextView.textDidBeginEditingNotification),
            center.publisher(for: UITextField.textDidEndEditingNotification),
            center.publisher(for: UITextView.textDidEndEditingNotification)
        )
        // The next turn, once the responder change that posted it has finished.
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _ in
            guard let self else {
                return
            }
            isEditing = self.isEditingText()
        }
    }

    // MARK: Internal

    @Published private(set) var isEditing: Bool

    static func firstResponderIsEditingText() -> Bool {
        FirstResponder.found = nil
        UIApplication.shared.sendAction(#selector(UIResponder.noorListFindFirstResponder), to: nil, from: nil, for: nil)
        defer { FirstResponder.found = nil }
        switch FirstResponder.found {
        case is UITextField:
            return true
        case let textView as UITextView:
            return textView.isEditable
        default:
            return false
        }
    }

    // MARK: Private

    private let isEditingText: @MainActor () -> Bool
    private var cancellable: AnyCancellable?
}

@MainActor
private enum FirstResponder {
    weak static var found: UIResponder?
}

extension UIResponder {
    @objc
    fileprivate func noorListFindFirstResponder() {
        FirstResponder.found = self
    }
}

public extension View {
    /// In a `NoorList` that selects rows on Mac, runs `open` when the user double-clicks the row or presses
    /// Return on it. Elsewhere it changes nothing.
    func noorListRowOpen(_ open: @escaping Action) -> some View {
        modifier(NoorListRowOpenModifier(open: open))
    }
}

extension View {
    /// In a `NoorList` that selects rows on Mac, adds Edit Note to the row's right-click menu.
    func noorListRowEdit(_ edit: Action?) -> some View {
        modifier(NoorListRowEditModifier(edit: edit))
    }
}

private struct NoorListRowEditModifier: ViewModifier {
    let edit: Action?

    @Environment(\.noorListRowRegistry) private var registry
    @Environment(\.noorListRowID) private var id
    @State private var token = UUID()
    @State private var box = NoorListActionBox()

    func body(content: Content) -> some View {
        box.action = edit
        return content
            .onAppear {
                if let id {
                    registry?.setEdit(box, for: id, token: token)
                }
            }
            .onDisappear {
                if let id {
                    registry?.removeEdit(for: id, token: token)
                }
            }
    }
}

private struct NoorListRowOpenModifier: ViewModifier {
    let open: Action

    @Environment(\.noorListRowRegistry) private var registry
    @Environment(\.noorListRowID) private var id
    @State private var token = UUID()
    @State private var box = NoorListActionBox()

    func body(content: Content) -> some View {
        box.action = open
        return content
            // Alongside the list's own click, which selects the row.
            .simultaneousGesture(TapGesture(count: 2).onEnded { [box] in box.action?() })
            .onAppear {
                if let id {
                    registry?.setOpen(box, for: id, token: token)
                }
            }
            .onDisappear {
                if let id {
                    registry?.removeOpen(for: id, token: token)
                }
            }
    }
}

/// Tags a `NoorListRows` row with its id in a Mac `NoorList` that selects rows, and registers its delete,
/// which is `nil` while the row can't be deleted or is being deleted.
struct NoorListSelectableRow: ViewModifier {
    let id: AnyHashable
    let delete: Action?

    @Environment(\.noorListIsSelectable) private var isSelectable
    @Environment(\.noorListRowRegistry) private var registry
    @State private var box = NoorListActionBox()

    func body(content: Content) -> some View {
        if isSelectable {
            let _ = box.action = delete
            content
                .tag(id)
                .environment(\.noorListRowID, id)
                .environment(\.noorListSelectsRows, true)
                // Not removed on disappear: a selected row scrolled away still deletes with the selection.
                .onAppear { registry?.setDelete(box, for: id) }
        } else {
            content
        }
    }
}

/// Marks a row that shows its own right-click menu, so the Mac list menu leaves it alone.
struct NoorListRowOwnMenu: ViewModifier {
    @Environment(\.noorListRowRegistry) private var registry
    @Environment(\.noorListRowID) private var id
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear {
                if let id {
                    registry?.setHasOwnMenu(for: id, token: token)
                }
            }
            .onDisappear {
                if let id {
                    registry?.removeHasOwnMenu(for: id, token: token)
                }
            }
    }
}

private struct NoorListIsSelectableKey: EnvironmentKey {
    static let defaultValue = false
}

private struct NoorListSelectsRowsKey: EnvironmentKey {
    static let defaultValue = false
}

private struct NoorListRowClickRunsActionKey: EnvironmentKey {
    static let defaultValue = false
}

private struct NoorListRowRegistryKey: EnvironmentKey {
    static let defaultValue: NoorListRowRegistry? = nil
}

private struct NoorListRowIDKey: EnvironmentKey {
    static let defaultValue: AnyHashable? = nil
}

extension EnvironmentValues {
    /// Whether the enclosing `NoorList` selects its rows on click, as on Mac.
    var noorListIsSelectable: Bool {
        get { self[NoorListIsSelectableKey.self] }
        set { self[NoorListIsSelectableKey.self] = newValue }
    }

    /// Whether this view is in a row that a click selects, as in Mac lists. The row then opens on double-click
    /// or Return (`noorListRowOpen`) instead of a click.
    public internal(set) var noorListSelectsRows: Bool {
        get { self[NoorListSelectsRowsKey.self] }
        set { self[NoorListSelectsRowsKey.self] = newValue }
    }

    /// Whether a click still runs the row's action in a list that selects rows, as Translations' tick.
    var noorListRowClickRunsAction: Bool {
        get { self[NoorListRowClickRunsActionKey.self] }
        set { self[NoorListRowClickRunsActionKey.self] = newValue }
    }

    var noorListRowRegistry: NoorListRowRegistry? {
        get { self[NoorListRowRegistryKey.self] }
        set { self[NoorListRowRegistryKey.self] = newValue }
    }

    /// The id of the enclosing selectable `NoorListRows` row.
    var noorListRowID: AnyHashable? {
        get { self[NoorListRowIDKey.self] }
        set { self[NoorListRowIDKey.self] = newValue }
    }
}
