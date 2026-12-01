//
//  BookmarksViewController.swift
//
//
//  Created by Mohamed Afifi on 2023-07-13.
//

#if !QURAN_SYNC
import Combine
import Localization
import NoorUI
import SwiftUI
import UIx

final class BookmarksViewController: UIHostingController<BookmarksView> {
    // MARK: Lifecycle

    init(viewModel: BookmarksViewModel, isMac: Bool = ProcessInfo.processInfo.isMacCatalystApp) {
        self.viewModel = viewModel
        self.isMac = isMac
        super.init(rootView: BookmarksView(viewModel: viewModel))

        initialize()
    }

    @available(*, unavailable)
    @MainActor
    dynamic required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Private

    private var editController: NavigationEditModeController?
    private let viewModel: BookmarksViewModel
    private let isMac: Bool
    private var cancellables: Set<AnyCancellable> = []

    private var currentEditMode: EditMode? {
        if viewModel.bookmarks.isEmpty {
            return nil
        }
        return viewModel.editMode
    }

    private func initialize() {
        title = lAndroid("menu_bookmarks")
        editController = NavigationEditModeController(
            navigationItem: navigationItem,
            reload: viewModel.objectWillChange.eraseToAnyPublisher(),
            editMode: Binding(
                get: { [weak self] in self?.currentEditMode },
                set: { [weak self] value in self?.viewModel.editMode = value ?? .inactive }
            ),
            listItems: isMac ? [deleteAllMenuButton] : [],
            showsEditButton: !isMac
        )

        viewModel.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.updateDeleteAllButton() }
            .store(in: &cancellables)
    }

    /// On Mac, where there is no edit mode, Delete All is in the ⋯ menu, which shows while there are bookmarks.
    private var deleteAllMenuButton: UIBarButtonItem {
        NavigationBarButton.overflow(menu: UIMenu(children: [
            UIAction(
                title: l("bookmarks.delete-all"),
                image: NoorSystemImage.delete.uiImage,
                attributes: .destructive
            ) { [weak self] _ in
                self?.confirmDeleteAll(nil)
            },
        ]))
    }

    private func updateDeleteAllButton() {
        if !isMac, viewModel.editMode.isEditing && !viewModel.bookmarks.isEmpty {
            navigationItem.leftBarButtonItem = NavigationBarButton.deleteAll { [weak self] in
                self?.confirmDeleteAll($0)
            }
        } else {
            addCloudSyncInfo()
        }
    }

    private func confirmDeleteAll(_ sourceBarButtonItem: UIBarButtonItem?) {
        let alert = DeleteAllConfirmation.make(
            message: l("bookmarks.delete-all.confirmation"),
            sourceBarButtonItem: sourceBarButtonItem
        ) { [weak self] in
            Task { await self?.viewModel.deleteAll() }
        }
        present(alert, animated: true)
    }
}
#endif
