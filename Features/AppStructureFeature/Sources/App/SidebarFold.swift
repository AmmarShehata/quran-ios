//
//  SidebarFold.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import CoreGraphics

/// Whether the Mac sidebar is folded down to its icons. A narrow window folds it on its own, without changing what
/// the user chose for wide ones.
struct SidebarFold {
    // MARK: Lifecycle

    init(isFoldedByUser: Bool) {
        self.isFoldedByUser = isFoldedByUser
    }

    // MARK: Internal

    /// The user's choice for windows wide enough for the full sidebar.
    private(set) var isFoldedByUser: Bool

    var isFolded: Bool {
        isNarrow ? !isExpandedWhileNarrow : isFoldedByUser
    }

    /// Folds or expands the sidebar. In a narrow window that lasts only until the window is wide again.
    mutating func toggle() {
        if isNarrow {
            isExpandedWhileNarrow.toggle()
        } else {
            isFoldedByUser.toggle()
        }
    }

    mutating func setWindowWidth(_ width: CGFloat) {
        let isNarrow = width < Self.narrowWidth
        guard isNarrow != self.isNarrow else { return }
        self.isNarrow = isNarrow
        isExpandedWhileNarrow = false
    }

    // MARK: Private

    /// Below this, the full sidebar takes a third of the window or more.
    private static let narrowWidth: CGFloat = 700

    private var isNarrow = false
    private var isExpandedWhileNarrow = false
}
