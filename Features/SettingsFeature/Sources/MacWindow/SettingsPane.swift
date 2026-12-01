//
//  SettingsPane.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

/// A pane of the Mac Settings window, listed in the window's sidebar.
public enum SettingsPane: String, CaseIterable, Sendable {
    case general
    case appIcon
    case mushaf
    case audio
    case downloads
    case translations
    case diagnostics

    // MARK: Public

    /// The panes the Mac Settings window lists, in sidebar order.
    public static func macPanes(isAppIconAvailable: Bool) -> [SettingsPane] {
        allCases.filter { $0 != .appIcon || isAppIconAvailable }
    }
}
