//
//  MacHoverListRow.swift
//
//
//  Created by Ammar Shehata on 2026-11-28.
//

import SwiftUI

extension View {
    /// On Mac, fills the list row with the hovered menu row's grey while the pointer is anywhere over the row.
    /// - Parameter background: The row's background while it isn't hovered, on iPad and iPhone too. Pass it here, as an
    ///   inner `listRowBackground` would win over the hover. `nil` keeps the list's own.
    public func macHoverListRow(background: Color? = nil) -> some View {
        modifier(MacHoverListRow(background: background))
    }
}

private struct MacHoverListRow: ViewModifier {
    let background: Color?
    @State private var isHovered = false

    func body(content: Content) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            content
                // The content sits inside the list's row insets and can be narrower than the row.
                // Fill the row and reach past the insets so the whole row reacts; the cell's bounds clip the overshoot.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle().inset(by: -rowInsetOvershoot))
                .listRowBackground(isHovered ? Color.systemFill : background)
                .onHover { isHovered = $0 }
        } else if let background {
            content.listRowBackground(background)
        } else {
            content
        }
    }

    /// More than any list row inset; only reaches as far as the row itself.
    private let rowInsetOvershoot: CGFloat = 50
}
