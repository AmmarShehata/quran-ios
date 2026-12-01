//
//  SettingsWindowViewController.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import UIKit

/// The Mac Settings window: a sidebar of panes, each in its own navigation stack,
/// reached without Back as in macOS System Settings.
public final class SettingsWindowViewController: UITabBarController, UITabBarControllerDelegate {
    // MARK: Lifecycle

    init(panes: [SettingsPane], viewControllers: [UIViewController]) {
        self.panes = panes
        super.init(nibName: nil, bundle: nil)
        setViewControllers(viewControllers, animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Public

    override public func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        #if targetEnvironment(macCatalyst)
        if #available(macCatalyst 18.0, *) {
            mode = .tabSidebar
            sidebar.isHidden = false
        }
        #endif
    }

    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateWindowTitle()
    }

    /// Shows `pane`, if the window lists it.
    public func select(_ pane: SettingsPane) {
        guard let index = panes.firstIndex(of: pane) else {
            return
        }
        selectedIndex = index
        updateWindowTitle()
    }

    /// Menu bar command (⌘,) while Settings is key: keeps this window in front,
    /// so the command stays enabled here as it is in the main window.
    @objc
    public func showSettings(_ sender: Any?) {
        view.window?.makeKeyAndVisible()
    }

    public func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        updateWindowTitle()
    }

    // MARK: Internal

    let panes: [SettingsPane]

    // MARK: Private

    private func updateWindowTitle() {
        view.window?.windowScene?.title = selectedViewController?.tabBarItem.title
    }
}
