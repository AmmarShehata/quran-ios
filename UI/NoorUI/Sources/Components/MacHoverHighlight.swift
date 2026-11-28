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
}

private struct MacHoverHighlight<S: Shape>: ViewModifier {
    let shape: S
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .overlay {
                shape.fill(isHovered ? Color.systemFill : .clear)
                    .allowsHitTesting(false)
            }
            .onHover { isHovered = ProcessInfo.processInfo.isMacCatalystApp && $0 }
    }
}
