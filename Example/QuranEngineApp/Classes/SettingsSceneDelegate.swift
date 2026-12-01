//
//  SettingsSceneDelegate.swift
//  QuranEngineApp
//
//  Created by Ammar Shehata on 2026-12-01.
//

import AppStructureFeature
import UIKit

/// The Mac Settings window's scene.
class SettingsSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        window = SettingsScene.connect(windowScene, session: session, options: connectionOptions, container: Container.shared)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        SettingsScene.continue(userActivity, in: window)
    }

    /// A link opened while Settings is frontmost belongs to the main window.
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        SceneDelegate.showMainWindow(handling: URLContexts.first)
    }
}
