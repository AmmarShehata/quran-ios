//
//  SettingsScene.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import AppDependencies
import NoorUI
import SettingsFeature
import UIKit
import VLogging

/// The Mac Settings window: a scene of its own that ⌘, opens or brings forward on a pane.
/// It never comes back on its own at launch; only a request carrying its activity opens it.
@MainActor
public enum SettingsScene {
    // MARK: Public

    public static let configurationName = "Settings Configuration"
    public static let activityType = "com.quran.settings"

    public static func activity(for pane: SettingsPane) -> NSUserActivity {
        let activity = NSUserActivity(activityType: activityType)
        activity.userInfo = [paneKey: pane.rawValue]
        return activity
    }

    public static func pane(from activity: NSUserActivity) -> SettingsPane? {
        guard activity.activityType == activityType, let rawValue = activity.userInfo?[paneKey] as? String else {
            return nil
        }
        return SettingsPane(rawValue: rawValue)
    }

    /// Whether a connecting scene was asked for by `open`, rather than restored from a previous run.
    public static func isSettingsRequest(activityTypes: [String]) -> Bool {
        activityTypes.contains(activityType)
    }

    /// Opens the Settings window on `pane`, or brings the open one forward and shows `pane`.
    public static func open(pane: SettingsPane = .general, requestingScene: UIScene?) {
        // Only the Mac supports a second scene, and it runs iOS 26 APIs.
        guard #available(iOS 17.0, *) else {
            return
        }
        let options = UIScene.ActivationRequestOptions()
        options.requestingScene = requestingScene
        let activity = activity(for: pane)
        let request = if let session = UIApplication.shared.openSessions.first(where: { $0.configuration.name == configurationName }) {
            UISceneSessionActivationRequest(session: session, userActivity: activity, options: options)
        } else {
            UISceneSessionActivationRequest(role: .windowApplication, userActivity: activity, options: options)
        }
        UIApplication.shared.activateSceneSession(for: request) { error in
            logger.error("Settings window: activation failed \(error)")
        }
    }

    /// Builds the Settings window, or destroys a session restored from a previous run and returns `nil`.
    public static func connect(
        _ windowScene: UIWindowScene,
        session: UISceneSession,
        options: UIScene.ConnectionOptions,
        container: AppDependencies
    ) -> UIWindow? {
        guard isSettingsRequest(activityTypes: options.userActivities.map(\.activityType)) else {
            logger.info("Settings window: discarding a restored session")
            openMainSceneIfNeeded(besides: session)
            UIApplication.shared.requestSceneSessionDestruction(session, options: nil)
            return nil
        }
        // Links and other content go to the main window, never here.
        windowScene.activationConditions.canActivateForTargetContentIdentifierPredicate = NSPredicate(value: false)
        let pane = options.userActivities.lazy.compactMap { pane(from: $0) }.first ?? .general

        let window = UIWindow(windowScene: windowScene)
        window.overrideUserInterfaceStyle = ThemeService.shared.userInterfaceStyle
        container.appIconService().applyAccent(to: window)
        // A fixed size, like most Mac settings windows; long panes scroll.
        windowScene.sizeRestrictions?.minimumSize = fixedSize
        windowScene.sizeRestrictions?.maximumSize = fixedSize
        #if targetEnvironment(macCatalyst)
        if #available(macCatalyst 16.0, *) {
            windowScene.sizeRestrictions?.allowsFullScreen = false
        }
        #endif
        window.rootViewController = SettingsWindowBuilder(container: container).build(selecting: pane)
        window.makeKeyAndVisible()
        return window
    }

    /// Shows the pane an `open` asked for in the already open Settings window.
    public static func `continue`(_ activity: NSUserActivity, in window: UIWindow?) {
        guard let pane = pane(from: activity) else {
            return
        }
        (window?.rootViewController as? SettingsWindowViewController)?.select(pane)
    }

    // MARK: Private

    private static let paneKey = "pane"
    private static let fixedSize = CGSize(width: 720, height: 600)

    /// Opens a main window when the app would otherwise come up with none,
    /// as after quitting with only the Settings window open.
    private static func openMainSceneIfNeeded(besides session: UISceneSession) {
        let others = UIApplication.shared.openSessions.filter { $0 != session }
        guard MainSceneGuard.needsMainScene(openConfigurationNames: others.map(\.configuration.name)),
              #available(iOS 17.0, *)
        else {
            return
        }
        UIApplication.shared.activateSceneSession(for: UISceneSessionActivationRequest(role: .windowApplication)) { error in
            logger.error("Settings window: opening the main window failed \(error)")
        }
    }
}
