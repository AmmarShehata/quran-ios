//
//  SidebarPreferences.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Preferences

struct SidebarPreferences {
    // MARK: Lifecycle

    private init() {}

    // MARK: Internal

    static let shared = SidebarPreferences()

    @Preference(isFolded)
    var isFolded: Bool

    // MARK: Private

    private static let isFolded = PreferenceKey<Bool>(key: "macSidebarFolded", defaultValue: false)
}
