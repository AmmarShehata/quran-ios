//
//  SceneDelegate.swift
//  QuranEngineApp
//
//  Created by Mohamed Afifi on 2023-06-24.
//

import AppStructureFeature
import NoorUI
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    // MARK: Internal

    var window: UIWindow?
    private var launchBuilder: LaunchBuilder?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        if refuseDuplicate(session: session, connectionOptions: connectionOptions) {
            return
        }

        let window = UIWindow(windowScene: windowScene)
        window.overrideUserInterfaceStyle = ThemeService.shared.userInterfaceStyle
        self.window = window

        launchBuilder = LaunchBuilder(container: container)
        let launchStartup = launchBuilder?.launchStartup()
        launchStartup?.launch(from: window)

        self.launchStartup = launchStartup

        // A link that launches the app arrives here, not in `scene(_:openURLContexts:)`.
        if let urlContext = connectionOptions.urlContexts.first {
            launchStartup?.handleIncomingUrl(urlContext: urlContext)
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let urlContext: UIOpenURLContext = URLContexts.first else {
            return
        }
        launchStartup?.handleIncomingUrl(urlContext: urlContext)
    }

    /// Brings the main window forward and hands it a link, if any.
    /// Other scenes (a refused duplicate, the Mac Settings window) send their links here.
    static func showMainWindow(handling urlContext: UIOpenURLContext?, excluding session: UISceneSession? = nil) {
        let mainScene = UIApplication.shared.connectedScenes.first {
            $0.session != session && $0.session.configuration.name == MainSceneGuard.configurationName && $0.delegate is SceneDelegate
        }
        guard let mainScene else {
            return
        }
        // Only the Mac supports a second scene, and it runs iOS 26 APIs.
        if #available(iOS 17.0, *) {
            UIApplication.shared.activateSceneSession(for: UISceneSessionActivationRequest(session: mainScene.session))
        }
        if let urlContext {
            (mainScene.delegate as? SceneDelegate)?.launchStartup?.handleIncomingUrl(urlContext: urlContext)
        }
    }

    // MARK: Private

    private var launchStartup: LaunchStartup?

    private let container = Container.shared

    /// Destroys a second main scene, brings the existing main window forward, and hands it any link.
    private func refuseDuplicate(session: UISceneSession, connectionOptions: UIScene.ConnectionOptions) -> Bool {
        let others = UIApplication.shared.connectedScenes.filter { $0.session != session }
        guard MainSceneGuard.isDuplicate(
            connectingConfigurationName: session.configuration.name,
            otherConnectedConfigurationNames: others.map(\.session.configuration.name)
        ) else {
            return false
        }
        UIApplication.shared.requestSceneSessionDestruction(session, options: nil)
        Self.showMainWindow(handling: connectionOptions.urlContexts.first, excluding: session)
        return true
    }
}
