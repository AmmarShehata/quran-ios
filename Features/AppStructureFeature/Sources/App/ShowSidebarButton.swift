//
//  ShowSidebarButton.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import NoorUI
import UIKit

/// Puts a button that brings the Mac sidebar back first in every section's toolbar while the sidebar is hidden.
/// UIKit only offers View > Show Sidebar.
@available(iOS 18.0, *)
@MainActor
final class ShowSidebarButton: NSObject, UITabBarController.Sidebar.Delegate {
    // MARK: Lifecycle

    init(tabBarController: UITabBarController) {
        self.tabBarController = tabBarController
        super.init()
        // macOS reopens the app with the sidebar as it was left, without telling the delegate.
        update()
    }

    // MARK: Internal

    func tabBarController(
        _ tabBarController: UITabBarController,
        sidebarVisibilityWillChange sidebar: UITabBarController.Sidebar,
        animator: any UITabBarController.Sidebar.Animating
    ) {
        update()
    }

    func setShown(_ isShown: Bool) {
        let navigationItems = isShown ? rootNavigationItems : []
        for section in sections where !navigationItems.contains(section.navigationItem) {
            section.removeButton()
        }
        sections = navigationItems.map { navigationItem in
            sections.first { $0.navigationItem === navigationItem } ?? Section(navigationItem: navigationItem, button: makeButton())
        }
    }

    // MARK: Private

    /// A section's toolbar showing the button. Screens replace their leading items as their content changes, like
    /// Bookmarks, so the button goes back in whenever it's dropped.
    @MainActor
    private final class Section {
        // MARK: Lifecycle

        init(navigationItem: UINavigationItem, button: UIBarButtonItem) {
            self.navigationItem = navigationItem
            self.button = button
            insertButton()
            observations = [
                navigationItem.observe(\.leftBarButtonItem) { [weak self] _, _ in
                    MainActor.assumeIsolated { self?.insertButton() }
                },
                navigationItem.observe(\.leftBarButtonItems) { [weak self] _, _ in
                    MainActor.assumeIsolated { self?.insertButton() }
                },
            ]
        }

        // MARK: Internal

        let navigationItem: UINavigationItem

        func removeButton() {
            observations = []
            navigationItem.leftBarButtonItems?.removeAll { $0 === button }
        }

        // MARK: Private

        private let button: UIBarButtonItem
        private var observations: [NSKeyValueObservation] = []
        /// The items the screen itself set, shown after the button.
        private var screenItems: [UIBarButtonItem] = []

        private func insertButton() {
            let items = navigationItem.leftBarButtonItems ?? []
            guard !items.contains(button) else { return }
            // Setting `leftBarButtonItem` replaces only the first item, which was the button, and keeps the rest.
            // The screen meant to replace its own items, so they go too.
            if items == screenItems {
                screenItems = []
            } else if !screenItems.isEmpty, Array(items.dropFirst()) == screenItems {
                screenItems = Array(items.prefix(1))
            } else {
                screenItems = items
            }
            navigationItem.leftBarButtonItems = [button] + screenItems
        }
    }

    private weak var tabBarController: UITabBarController?
    private var sections: [Section] = []

    /// Follows the sidebar once the change under way is done. The animator's completion can come seconds later.
    private func update() {
        Task { [weak self] in
            guard let self, let sidebar = tabBarController?.sidebar else { return }
            // The reader hides the sidebar for as long as it's open, so the section under it stays as it is.
            guard !sidebar.isHidden || !isReading else { return }
            setShown(sidebar.isHidden)
        }
    }

    private var isReading: Bool {
        let navigationController = tabBarController?.selectedViewController as? UINavigationController
        return navigationController?.topViewController?.hidesBottomBarWhenPushed == true
    }

    private var rootNavigationItems: [UINavigationItem] {
        (tabBarController?.viewControllers ?? []).compactMap { viewController in
            (viewController as? UINavigationController)?.viewControllers.first?.navigationItem
        }
    }

    private func makeButton() -> UIBarButtonItem {
        // UIKit's own name for the command, as in the View menu, in every language it supports.
        let title = Bundle(for: UITabBarController.self).localizedString(forKey: "Show Sidebar", value: nil, table: nil)
        return NavigationBarButton.secondary(image: .sidebar, accessibilityLabel: title) { [weak self] in
            self?.tabBarController?.toggleSidebar(nil)
        }
    }
}
