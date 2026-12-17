//
//  AppViewController.swift
//  Quran
//
//  Created by Mohamed Afifi on 4/19/16.
//
//  Quran for iOS is a Quran reading application for iOS.
//  Copyright (C) 2017  Quran.com
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//

import Crashing
import FeaturesSupport
import Localization
import NoorUI
import QuranKit
import QuranTextKit
import SearchFeature
import SettingsFeature
import SwiftUI
import UIKit
import VLogging
import WhatsNewFeature

protocol AppPresenter: UITabBarController {
}

class AppViewController: UITabBarController, UITabBarControllerDelegate, AppPresenter {
    // MARK: Lifecycle

    init(interactor: AppInteractor, whatsNewController: AppWhatsNewController, isAppIconAvailable: Bool) {
        self.interactor = interactor
        self.whatsNewController = whatsNewController
        self.isAppIconAvailable = isAppIconAvailable
        super.init(nibName: nil, bundle: nil)
        interactor.presenter = self
        interactor.start()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Open

    override open var shouldAutorotate: Bool {
        visibleViewController?.shouldAutorotate ?? super.shouldAutorotate
    }

    override open var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        visibleViewController?.supportedInterfaceOrientations ?? super.supportedInterfaceOrientations
    }

    // MARK: Internal

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        #if targetEnvironment(macCatalyst)
        if #available(macCatalyst 18.0, *) {
            mode = .tabSidebar
            foldingSidebar = FoldingSidebar(
                tabBarController: self,
                select: { [weak self] in self?.showTab($0) },
                openSettings: { [weak self] in self?.showSettings(nil) }
            )
        }
        #endif
        updateCrashContext(selectedIndex: selectedIndex)
    }

    /// Opens the Quran on the deep linked sura or ayah, replacing whatever the home tab
    /// currently shows so links never stack Quran screens on top of each other.
    func navigate(to deepLink: QuranDeepLink) {
        switch deepLink {
        case .sura(let sura):
            navigate(to: QuranLocation.sura(sura))
        case .ayah(let ayah):
            navigate(to: QuranLocation.ayah(ayah))
        }
    }

    func navigate(to location: QuranLocation) {
        guard let homeTab = viewControllers?.first as? TabViewController else {
            logger.error("Deep link: home tab is unavailable")
            return
        }
        presentedViewController?.dismiss(animated: false)
        selectedIndex = 0
        homeTab.popToRootViewController(animated: false)

        switch location {
        case .page(let page):
            homeTab.quranNavigator.navigateTo(page: page, lastPage: nil)
        case .sura(let sura):
            homeTab.quranNavigator.navigateTo(page: sura.page, lastPage: nil)
        case .ayah(let ayah):
            homeTab.quranNavigator.navigateTo(ayah: ayah, lastPage: nil)
        }
    }

    /// Switches to the Bookmarks tab at its root.
    func showBookmarks() {
        guard let index = viewControllers?.firstIndex(where: { $0 is BookmarksTabViewController }),
              let bookmarksTab = viewControllers?[index] as? BookmarksTabViewController
        else {
            logger.error("Bookmarks: bookmarks tab is unavailable")
            return
        }
        bookmarksTab.popToRootViewController(animated: false)
        selectedIndex = index
        updateCrashContext(selectedIndex: index)
    }

    /// Menu bar command: switches to the Search tab.
    @objc
    func showSearch(_ sender: Any?) {
        selectTab { $0 is SearchTabViewController }
    }

    /// Menu bar command: switches to a sidebar section. The section already showing goes back to its
    /// first screen, as clicking a selected tab does, so it also leaves the reader.
    @objc
    func showSection(_ sender: Any?) {
        guard let section = Self.section(of: sender),
              let viewController = viewControllers?.first(where: { section.matches($0) })
        else {
            return
        }
        showTab(viewController)
    }

    /// Menu bar command: folds the Mac sidebar down to its icons or expands it, where UIKit would hide or show it.
    override func toggleSidebar(_ sender: Any?) {
        if #available(iOS 18.0, *), let foldingSidebar {
            foldingSidebar.toggle()
        } else {
            super.toggleSidebar(sender)
        }
    }

    /// The reader hides the tab bar while it's open. On Mac that's the sidebar, full or folded.
    @available(iOS 18.0, *)
    override func setTabBarHidden(_ hidden: Bool, animated: Bool) {
        super.setTabBarHidden(hidden, animated: animated)
        foldingSidebar?.isReading = hidden
    }

    override var selectedViewController: UIViewController? {
        didSet { updateSidebar() }
    }

    override var selectedIndex: Int {
        didSet { updateSidebar() }
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if #available(iOS 18.0, *) {
            foldingSidebar?.setWindowWidth(view.bounds.width)
        }
    }

    /// Menu bar command: asks for a page or sura and opens it.
    @objc
    func showGoTo(_ sender: Any?) {
        let goTo = GoToBuilder().build(
            open: { [weak self] location in self?.navigate(to: location) },
            cancel: { [weak self] in self?.dismiss(animated: true) }
        )
        // Only a popover can be open here, such as the verse menu; it gives way to the sheet.
        if presentedViewController != nil {
            dismiss(animated: false)
        }
        present(goTo, animated: true)
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action {
        case #selector(showSection(_:)), #selector(showGoTo(_:)):
            // A sheet finishes first; a popover doesn't block the window.
            let presented = presentedViewController
            return presented == nil || presented?.modalPresentationStyle == .popover
        case #selector(toggleSidebar(_:)):
            if #available(iOS 18.0, *), let foldingSidebar, foldingSidebar.isReading {
                return false
            }
            return super.canPerformAction(action, withSender: sender)
        default:
            return super.canPerformAction(action, withSender: sender)
        }
    }

    override func validate(_ command: UICommand) {
        super.validate(command)
        if command.action == #selector(showSection(_:)) {
            let isSelected = selectedViewController.map { Self.section(of: command)?.matches($0) == true }
            command.state = isSelected == true ? .on : .off
        }
        if command.action == #selector(toggleSidebar(_:)), #available(iOS 18.0, *), let foldingSidebar {
            command.title = foldingSidebar.isFolded ? l("sidebar.expand") : l("sidebar.fold")
        }
    }

    /// Menu bar command: opens the Settings window on Mac, or switches to the Settings tab.
    @objc
    func showSettings(_ sender: Any?) {
        if ProcessInfo.processInfo.isMacCatalystApp {
            SettingsScene.open(pane: .general, requestingScene: view.window?.windowScene)
            return
        }
        selectTab { $0 is SettingsTabViewController }
    }

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        previousTabOrientations = tabBarController.supportedInterfaceOrientations
        return true
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        crashContext.setNavigationPhase("tab_switching")
        updateCrashContext(selectedIndex: tabBarController.selectedIndex)
        crashContext.setNavigationPhase("idle")
        let targetMask = tabBarController.supportedInterfaceOrientations
        let previousMask = previousTabOrientations ?? targetMask
        previousTabOrientations = nil
        if let currentMask = tabBarController.view.window?.windowScene?.interfaceOrientation.asMask,
           let orientations = TabSwitchRotation.orientations(
               previousTab: previousMask,
               targetTab: targetMask,
               interface: currentMask,
               device: UIDevice.current.orientation.asInterfaceMask
           )
        {
            tabBarController.requestInterfaceOrientations(orientations)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // macOS reopens the window with the sidebar as it was, which may be hidden by the reader.
        updateSidebar()

        guard !hasStartedPostLaunchPresentation else { return }
        hasStartedPostLaunchPresentation = true

        whatsNewController.presentWhatsNewIfNeeded(
            from: self,
            onChooseAnotherIcon: isAppIconAvailable ? { [weak self] in self?.showAppIcons() } : nil
        )
    }

    // MARK: Private

    private let interactor: AppInteractor
    private let whatsNewController: AppWhatsNewController
    private let isAppIconAvailable: Bool
    private var hasStartedPostLaunchPresentation = false
    /// The orientations the tab being left supported, captured before a tab switch.
    private var previousTabOrientations: UIInterfaceOrientationMask?

    private static func section(of sender: Any?) -> MacSection? {
        ((sender as? UICommand)?.propertyList as? String).flatMap(MacSection.init)
    }

    private let tabNames = ["home", "notes", "bookmarks", "search", "settings"]

    /// The `FoldingSidebar` on Mac, stored without its type because that needs iOS 18.
    private var foldingSidebarStorage: AnyObject?

    @available(iOS 18.0, *)
    private var foldingSidebar: FoldingSidebar? {
        get { foldingSidebarStorage as? FoldingSidebar }
        set { foldingSidebarStorage = newValue }
    }

    private var visibleViewController: UIViewController? {
        presentedViewController ?? selectedViewController
    }

    /// Opens the App Icon list in the Settings window on Mac, or in the Settings tab.
    private func showAppIcons() {
        if ProcessInfo.processInfo.isMacCatalystApp {
            SettingsScene.open(pane: .appIcon, requestingScene: view.window?.windowScene)
            return
        }
        guard let index = viewControllers?.firstIndex(where: { $0 is SettingsTabViewController }),
              let settingsTab = viewControllers?[index] as? SettingsTabViewController
        else {
            logger.error("App icon: settings tab is unavailable")
            return
        }
        selectedIndex = index
        updateCrashContext(selectedIndex: index)
        settingsTab.showAppIcons()
    }

    private func updateCrashContext(selectedIndex: Int) {
        let tab = tabNames.indices.contains(selectedIndex) ? tabNames[selectedIndex] : "unknown"
        crashContext.setSelectedTab(tab)
        crashContext.setScreen(tab)
        logger.info("Crash context: selected tab \(tab)")
    }

    /// Switches to a section, or back to its first screen if it's already showing.
    private func showTab(_ section: UIViewController) {
        if section === selectedViewController {
            (section as? UINavigationController)?.popToRootViewController(animated: true)
        } else {
            selectTab { $0 === section }
        }
    }

    private func updateSidebar() {
        if #available(iOS 18.0, *) {
            foldingSidebar?.update()
        }
    }

    private func selectTab(where matches: (UIViewController) -> Bool) {
        guard let index = viewControllers?.firstIndex(where: matches) else {
            logger.error("Menu: tab is unavailable")
            return
        }
        selectedIndex = index
        updateCrashContext(selectedIndex: index)
    }
}

private extension UIDeviceOrientation {
    /// The interface orientation that matches this device orientation. Landscape is mirrored:
    /// a device rotated to its left shows the interface in landscape right.
    var asInterfaceMask: UIInterfaceOrientationMask? {
        switch self {
        case .portrait: return .portrait
        case .portraitUpsideDown: return .portraitUpsideDown
        case .landscapeLeft: return .landscapeRight
        case .landscapeRight: return .landscapeLeft
        default: return nil
        }
    }
}

private extension UIInterfaceOrientation {
    var asMask: UIInterfaceOrientationMask? {
        switch self {
        case .portrait: return .portrait
        case .portraitUpsideDown: return .portraitUpsideDown
        case .landscapeLeft: return .landscapeLeft
        case .landscapeRight: return .landscapeRight
        default: return nil
        }
    }
}
