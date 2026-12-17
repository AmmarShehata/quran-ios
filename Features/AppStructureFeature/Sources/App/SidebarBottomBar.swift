//
//  SidebarBottomBar.swift
//
//
//  Created by Ammar Shehata on 2026-12-03.
//

import Localization
import NoorUI
import SwiftUI

/// The bottom of the full Mac sidebar: a gear that opens the Settings window, and Fold Sidebar.
struct SidebarBottomBar: View {
    let openSettings: () -> Void
    let fold: () -> Void

    @ScaledMetric private var padding = 4

    var body: some View {
        HStack {
            SidebarBarButton(image: .settings, title: l("tab.settings"), action: openSettings)
            Spacer()
            SidebarBarButton(image: .sidebar, title: l("sidebar.fold"), action: fold)
        }
        // Tucked into the sidebar's bottom corners.
        .padding(padding)
    }
}

/// A small button at the bottom of the Mac sidebar, full or folded.
struct SidebarBarButton: View {
    let image: NoorSystemImage
    let title: String
    let action: () -> Void

    @ScaledMetric private var padding = 4

    var body: some View {
        Button(action: action) {
            image.image
                // Neutral like the sidebar's other controls; the app tint is for selection.
                .foregroundStyle(Color(uiColor: .secondaryLabel))
                .padding(padding)
                .contentShape(Rectangle())
        }
        .macFramelessButton(hoverIn: RoundedRectangle(cornerRadius: padding))
        .accessibilityLabel(title)
        .help(title)
    }
}
