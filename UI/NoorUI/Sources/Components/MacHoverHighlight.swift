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

    /// On Mac, fills the list row with the hovered menu row's grey while the pointer is anywhere over the row.
    public func macHoverListRow() -> some View {
        modifier(MacHoverListRow())
    }

    /// On Mac, drops the push-button frame the Mac idiom draws around a default-style button,
    /// and covers `shape` with the hover grey instead. iPad and iPhone keep their style.
    public func macFramelessButton(hoverIn shape: some Shape) -> some View {
        modifier(MacFramelessButton(shape: shape))
    }
}

private struct MacHoverListRow: ViewModifier {
    @State private var isHovered = false

    func body(content: Content) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            content
                // The content sits inside the list's row insets and can be narrower than the row.
                // Fill the row and reach past the insets so the whole row reacts; the cell's bounds clip the overshoot.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle().inset(by: -rowInsetOvershoot))
                // nil keeps the list's own row background.
                .listRowBackground(isHovered ? Color.systemFill : nil)
                .onHover { isHovered = $0 }
        } else {
            content
        }
    }

    /// More than any list row inset; only reaches as far as the row itself.
    private let rowInsetOvershoot: CGFloat = 50
}

private struct MacFramelessButton<S: Shape>: ViewModifier {
    let shape: S

    func body(content: Content) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            content
                .buttonStyle(.borderless)
                .macHoverHighlight(in: shape)
        } else {
            content
        }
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
