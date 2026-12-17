//
//  MacPageTopEdge.swift
//
//

import SwiftUI

extension View {
    /// Keeps the Mac toolbar from drawing a line across the top of a Quran page at rest. macOS draws its edge effect,
    /// with a line under the toolbar, over each page's scroll view, even in a page that isn't scrolled. A scrolled page
    /// keeps the effect, so its text doesn't run into the window title. Apply it to the page's scroll view.
    public func macPageTopEdge() -> some View {
        modifier(MacPageTopEdge())
    }
}

private struct MacPageTopEdge: ViewModifier {
    @State private var isAtTop = true

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), ProcessInfo.processInfo.isMacCatalystApp {
            content
                .scrollEdgeEffectHidden(isAtTop, for: .top)
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top < 1
                } action: { _, newValue in
                    isAtTop = newValue
                }
        } else {
            content
        }
    }
}
