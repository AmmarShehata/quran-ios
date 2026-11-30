//
//  MacHoverHighlight.swift
//
//
//  Created by Ammar Shehata on 2026-11-28.
//

import SwiftUI
import UIx

extension View {
    /// On Mac, covers `shape` with the hovered menu row's grey while the pointer is over the view.
    public func macHoverHighlight(in shape: some Shape) -> some View {
        modifier(MacHoverHighlight(shape: shape))
    }

    /// On Mac, fills the list row with the hovered menu row's grey while the pointer is over it.
    public func macHoverListRow() -> some View {
        modifier(MacHoverListRow())
    }
}

private struct MacHoverListRow: ViewModifier {
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            // nil keeps the list's own row background.
            .listRowBackground(isHovered ? Color.systemFill : nil)
            .onHover { isHovered = ProcessInfo.processInfo.isMacCatalystApp && $0 }
    }
}

private struct MacHoverHighlight<S: Shape>: ViewModifier {
    let shape: S
    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .overlay {
                // A disabled button doesn't react.
                shape.fill(isHovered && isEnabled ? Color.systemFill : .clear)
                    .allowsHitTesting(false)
            }
            .onHover { isHovered = ProcessInfo.processInfo.isMacCatalystApp && $0 }
    }
}
