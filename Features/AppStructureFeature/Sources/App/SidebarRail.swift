//
//  SidebarRail.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Localization
import NoorUI
import SwiftUI

/// The folded Mac sidebar: each section's icon, then Expand Sidebar and the settings gear at the bottom.
@available(iOS 18.0, *)
struct SidebarRail: View {
    // MARK: Internal

    struct Section {
        let title: String
        let image: UIImage
    }

    /// Reaches just past the window's close, minimize and zoom buttons above it.
    static let width: CGFloat = 84

    let sections: [Section]
    let selectedIndex: Int
    /// The height of the window's toolbar, which floats over the rail.
    let topInset: CGFloat
    let select: (Int) -> Void
    let expand: () -> Void
    let openSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(sections.indices, id: \.self) { index in
                sectionButton(index)
            }
            Spacer()
            SidebarBarButton(image: .sidebar, title: l("sidebar.expand"), action: expand)
            SidebarBarButton(image: .settings, title: l("tab.settings"), action: openSettings)
        }
        .padding(.vertical, padding)
        .padding(.top, topInset)
        .frame(width: Self.width)
        .frame(maxHeight: .infinity)
        .background(.regularMaterial, ignoresSafeAreaEdges: .all)
    }

    // MARK: Private

    @Environment(\.appearsActive) private var appearsActive

    // The full sidebar's row height and corners.
    @ScaledMetric private var rowHeight = 32
    @ScaledMetric private var rowWidth = 48
    @ScaledMetric private var cornerRadius = 8
    @ScaledMetric private var padding = 8

    private static let symbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .large)

    private func selectionColor(isSelected: Bool) -> Color {
        guard isSelected else { return .clear }
        return appearsActive ? .accentColor : .systemFill
    }

    private func sectionButton(_ index: Int) -> some View {
        let section = sections[index]
        let isSelected = index == selectedIndex
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        return Button {
            select(index)
        } label: {
            Image(uiImage: section.image.applyingSymbolConfiguration(Self.symbolConfiguration) ?? section.image)
                .renderingMode(.template)
                // The system's selection, as in the full sidebar: solid tint, or grey in an inactive window.
                .foregroundStyle(isSelected && appearsActive ? Color.white : .accentColor)
                .frame(width: rowWidth, height: rowHeight)
                .background(selectionColor(isSelected: isSelected), in: shape)
                .contentShape(shape)
        }
        .macFramelessButton(hoverIn: shape)
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help(section.title)
    }
}
