//
//  MacSection.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Localization
import UIKit

/// The Mac sidebar's sections, top to bottom. Their order gives them ⌘1 to ⌘4 in the View menu.
/// The menu bar is built before the tabs, so it can't read them.
enum MacSection: String, CaseIterable {
    case home
    case notes
    case bookmarks
    case search

    // MARK: Internal

    var title: String {
        switch self {
        case .home: "\(l("home.suras")) / \(l("home.juzs"))"
        case .notes: l("tab.notes")
        case .bookmarks: l("tab.bookmarks")
        case .search: l("tab.search")
        }
    }

    @MainActor
    func matches(_ viewController: UIViewController) -> Bool {
        switch self {
        case .home: viewController is HomeTabViewController
        case .notes: viewController is NotesTabViewController
        case .bookmarks: viewController is BookmarksTabViewController
        case .search: viewController is SearchTabViewController
        }
    }
}
