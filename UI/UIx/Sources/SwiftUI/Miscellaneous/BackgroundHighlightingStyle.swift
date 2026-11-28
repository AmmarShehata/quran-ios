//
//  BackgroundHighlightingStyle.swift
//
//
//  Created by Afifi, Mohamed on 8/1/21.
//

import SwiftUI

public struct BackgroundHighlightingStyle: ButtonStyle {
    // MARK: Lifecycle

    public init(highlightingColor: Color = .systemFill) {
        self.highlightingColor = highlightingColor
    }

    // MARK: Public

    public func makeBody(configuration: Configuration) -> some View {
        HighlightingLabel(configuration: configuration, highlightingColor: highlightingColor)
    }

    // MARK: Internal

    let highlightingColor: Color
}

/// On Mac the label also highlights while the pointer is over it, like a menu row.
private struct HighlightingLabel: View {
    // MARK: Internal

    let configuration: ButtonStyleConfiguration
    let highlightingColor: Color

    var body: some View {
        configuration
            .label
            .background(configuration.isPressed || isHovered ? highlightingColor : Color.clear)
            .onHover { isHovered = ProcessInfo.processInfo.isMacCatalystApp && $0 }
    }

    // MARK: Private

    @State private var isHovered = false
}
