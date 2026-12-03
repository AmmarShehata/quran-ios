//
//  SidebarSettingsButton.swift
//
//
//  Created by Ammar Shehata on 2026-12-03.
//

import Localization
import NoorUI
import SwiftUI

/// The gear at the bottom of the Mac sidebar that opens the Settings window.
struct SidebarSettingsButton: View {
    let action: () -> Void

    @ScaledMetric private var padding = 4

    var body: some View {
        Button(action: action) {
            NoorSystemImage.settings.image
                // Neutral like the sidebar's other controls; the app tint is for selection.
                .foregroundStyle(Color(uiColor: .secondaryLabel))
                .padding(padding)
                .contentShape(Rectangle())
        }
        .macFramelessButton(hoverIn: RoundedRectangle(cornerRadius: padding))
        .accessibilityLabel(lAndroid("menu_settings"))
        .help(lAndroid("menu_settings"))
        // Tucked into the sidebar's bottom-left corner.
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
