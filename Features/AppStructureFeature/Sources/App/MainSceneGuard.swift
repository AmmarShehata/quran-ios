//
//  MainSceneGuard.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

/// The app keeps one main window. On Mac, where a Settings window makes multiple scenes possible,
/// a second main scene (Dock ▸ New Window, a window-tab "+") is refused.
public enum MainSceneGuard {
    public static let configurationName = "Default Configuration"

    /// Whether a connecting scene would be a second main window.
    public static func isDuplicate(connectingConfigurationName: String?, otherConnectedConfigurationNames: [String?]) -> Bool {
        connectingConfigurationName == configurationName && otherConnectedConfigurationNames.contains(configurationName)
    }

    /// Whether no main window is open, as after quitting with only the Settings window open.
    public static func needsMainScene(openConfigurationNames: [String?]) -> Bool {
        !openConfigurationNames.contains(configurationName)
    }
}
