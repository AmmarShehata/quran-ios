//
//  NoorList.swift
//
//
//  Created by Mohamed Afifi on 2023-07-04.
//

import Localization
import SwiftUI
import UIx

public struct NoorList<Content: View>: View {
    public enum ListType {
        case app
        case searching
    }

    // MARK: Lifecycle

    /// With `selectsRowsOnMac`, a click on Mac selects a `NoorListRows` row instead of running its action:
    /// double-click or Return opens it, and right-click ▸ Delete or ⌫ deletes the selection. iPad and iPhone
    /// are unchanged. `rowClickRunsActionOnMac` keeps a click running the row's action, as Translations' tick.
    public init(
        listType: ListType = .app,
        selectsRowsOnMac: Bool = false,
        rowClickRunsActionOnMac: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self.listType = listType
        selectsRows = selectsRowsOnMac && ProcessInfo.processInfo.isMacCatalystApp
        rowClickRunsAction = rowClickRunsActionOnMac
    }

    // MARK: Public

    public var body: some View {
        configureList {
            if selectsRows {
                selectableList
            } else {
                List {
                    content
                }
            }
        }

        .listStyle(.insetGrouped)
    }

    // MARK: Private

    private let listType: ListType
    private let content: Content
    private let selectsRows: Bool
    private let rowClickRunsAction: Bool

    @State private var selection: Set<AnyHashable> = []
    @State private var registry = NoorListRowRegistry()
    @StateObject private var textEditing = NoorListTextEditingObserver()
    @State private var host = NoorListHost()

    @ViewBuilder
    private var selectableList: some View {
        let list = List(selection: $selection) {
            content
        }
        .environment(\.noorListIsSelectable, true)
        .environment(\.noorListRowClickRunsAction, rowClickRunsAction)
        .environment(\.noorListRowRegistry, registry)
        .background(deleteKey)

        if #available(iOS 16.0, *) {
            if rowClickRunsAction {
                list.contextMenu(forSelectionType: AnyHashable.self) { ids in
                    deleteMenuItem(for: ids)
                }
            } else {
                list.contextMenu(forSelectionType: AnyHashable.self) { ids in
                    deleteMenuItem(for: ids)
                } primaryAction: { ids in
                    NoorListSelection.open(for: ids, in: registry.rows)?()
                }
            }
        } else {
            list
        }
    }

    /// ⌫ deletes the selected rows. It stays off while text is being edited, such as in a search field or a
    /// sheet over the list, so the key edits the text there, and does nothing while a sheet covers the list.
    private var deleteKey: some View {
        Button(l("button.delete")) {
            guard !host.isCoveredByPresentation else {
                return
            }
            NoorListSelection.deletions(for: selection, in: registry.rows).forEach { $0() }
            selection.removeAll()
        }
        .keyboardShortcut(.delete, modifiers: [])
        .disabled(selection.isEmpty || textEditing.isEditing)
        .opacity(0)
        .frame(width: 0, height: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .background(NoorListHostView(host: host))
    }

    @ViewBuilder
    private func deleteMenuItem(for ids: Set<AnyHashable>) -> some View {
        let deletions = NoorListSelection.menuDeletions(for: ids, in: registry.rows)
        if !deletions.isEmpty {
            Button(role: .destructive) {
                deletions.forEach { $0() }
                selection.subtract(ids)
            } label: {
                Label { Text(l("button.delete")) } icon: { NoorSystemImage.delete.image }
            }
        }
    }

    @ViewBuilder
    private func configureList(@ViewBuilder list: () -> some View) -> some View {
        let list = list()
        switch listType {
        case .app:
            list.listStyle(.insetGrouped)
        case .searching:
            list.listStyle(.plain)
        }
    }
}
