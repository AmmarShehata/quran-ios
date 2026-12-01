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
/// double-click or Return.
struct NoorListRowActions {
    init(delete: Action? = nil, open: Action? = nil, hasOwnMenu: Bool = false) {
        self.delete = delete
        self.open = open
        self.hasOwnMenu = hasOwnMenu
    }

    /// `nil` while the row can't be deleted, including while it is being deleted.
    var delete: Action?
    var open: Action?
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
}

/// Rows of a Mac `NoorList` register their actions here by id while they are on screen.
///
/// A row registers with its own token, so a row that leaves after another row with the same id arrived,
/// such as a translation moving between sections, doesn't remove the new row's actions.
@MainActor
final class NoorListRowRegistry {
    // MARK: Internal

    var rows: [AnyHashable: NoorListRowActions] {
        var rows: [AnyHashable: NoorListRowActions] = [:]
        for (id, delete) in deletes {
            rows[id, default: NoorListRowActions()].delete = delete.value
        }
        for (id, open) in opens {
            rows[id, default: NoorListRowActions()].open = open.value
        }
        for id in ownMenus.keys {
            rows[id, default: NoorListRowActions()].hasOwnMenu = true
        }
        return rows
    }

    func setDelete(_ delete: Action?, for id: AnyHashable, token: UUID) {
        deletes[id] = Registration(token: token, value: delete)
    }

    func removeDelete(for id: AnyHashable, token: UUID) {
        if deletes[id]?.token == token {
            deletes[id] = nil
        }
    }

    func setOpen(_ open: @escaping Action, for id: AnyHashable, token: UUID) {
        opens[id] = Registration(token: token, value: open)
    }

    func removeOpen(for id: AnyHashable, token: UUID) {
        if opens[id]?.token == token {
            opens[id] = nil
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

    private var deletes: [AnyHashable: Registration<Action?>] = [:]
    private var opens: [AnyHashable: Registration<Action>] = [:]
    private var ownMenus: [AnyHashable: Registration<Void>] = [:]
}

/// Whether a text field or text view is editing, so ⌫ edits text rather than deleting the selected rows.
@MainActor
final class NoorListTextEditingObserver: ObservableObject {
    // MARK: Lifecycle

    init(center: NotificationCenter = .default) {
        let begin = Publishers.Merge(
            center.publisher(for: UITextField.textDidBeginEditingNotification),
            center.publisher(for: UITextView.textDidBeginEditingNotification)
        ).map { _ in true }
        let end = Publishers.Merge(
            center.publisher(for: UITextField.textDidEndEditingNotification),
            center.publisher(for: UITextView.textDidEndEditingNotification)
        ).map { _ in false }
        cancellable = begin.merge(with: end)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.isEditing = $0 }
    }

    // MARK: Internal

    @Published private(set) var isEditing = false

    // MARK: Private

    private var cancellable: AnyCancellable?
}

public extension View {
    /// In a `NoorList` that selects rows on Mac, runs `open` when the user double-clicks the row or presses
    /// Return on it. Elsewhere it changes nothing.
    func noorListRowOpen(_ open: @escaping Action) -> some View {
        modifier(NoorListRowOpenModifier(open: open))
    }
}

private struct NoorListRowOpenModifier: ViewModifier {
    let open: Action

    @Environment(\.noorListRowRegistry) private var registry
    @Environment(\.noorListRowID) private var id
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear {
                if let id {
                    registry?.setOpen(open, for: id, token: token)
                }
            }
            .onDisappear {
                if let id {
                    registry?.removeOpen(for: id, token: token)
                }
            }
    }
}

/// Tags a `NoorListRows` row with its id in a Mac `NoorList` that selects rows, and registers its delete.
struct NoorListSelectableRow: ViewModifier {
    let id: AnyHashable
    let delete: Action?

    @Environment(\.noorListIsSelectable) private var isSelectable
    @Environment(\.noorListRowRegistry) private var registry
    @State private var token = UUID()

    func body(content: Content) -> some View {
        if isSelectable {
            content
                .tag(id)
                .environment(\.noorListRowID, id)
                .environment(\.noorListSelectsRows, true)
                .onAppear { registry?.setDelete(delete, for: id, token: token) }
                .onChange(of: delete == nil) { _ in registry?.setDelete(delete, for: id, token: token) }
                .onDisappear { registry?.removeDelete(for: id, token: token) }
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
