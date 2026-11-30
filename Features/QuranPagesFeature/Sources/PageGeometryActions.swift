//
//  PageGeometryActions.swift
//
//
//  Created by Mohamed Afifi on 2024-10-06.
//

import Foundation
import QuranKit
import SwiftUI

public struct PageGeometryActions: Equatable {
    let id: AnyHashable
    public var word: @MainActor (CGPoint) -> Word?
    public var verse: @MainActor (CGPoint) -> AyahNumber?
    /// The word's frame on the page, in window coordinates, or `nil` if the page doesn't show it.
    public var wordFrame: @MainActor (Word) -> CGRect?

    public init(
        id: some Hashable,
        word: @escaping (CGPoint) -> Word?,
        verse: @escaping (CGPoint) -> AyahNumber?,
        wordFrame: @escaping (Word) -> CGRect? = { _ in nil }
    ) {
        self.id = id
        self.word = word
        self.verse = verse
        self.wordFrame = wordFrame
    }

    public nonisolated static func == (lhs: PageGeometryActions, rhs: PageGeometryActions) -> Bool {
        return lhs.id == rhs.id
    }
}

private struct PageGeometryActionsPreferenceKey: PreferenceKey {
    static var defaultValue: [PageGeometryActions] = []
    static func reduce(value: inout [PageGeometryActions], nextValue: () -> [PageGeometryActions]) {
        value.append(contentsOf: nextValue())
    }
}

/// Whether a page is on screen. A page the pager removed can keep its actions, with its last frame,
/// in the collected preference, so its actions check this before answering.
@MainActor
private final class PageVisibility {
    var isVisible = false
}

extension PageGeometryActions {
    @MainActor
    fileprivate func onlyWhileVisible(_ visibility: PageVisibility) -> PageGeometryActions {
        PageGeometryActions(
            id: id,
            word: { visibility.isVisible ? word($0) : nil },
            verse: { visibility.isVisible ? verse($0) : nil },
            wordFrame: { visibility.isVisible ? wordFrame($0) : nil }
        )
    }
}

@MainActor
private struct PageGeometryActionsViewModifier: ViewModifier {
    let actions: PageGeometryActions
    @State private var frame: CGRect = .zero
    @State private var visibility = PageVisibility()

    func body(content: Content) -> some View {
        content
            .preference(key: PageGeometryActionsPreferenceKey.self, value: [actions.onlyWhileVisible(visibility)])
            .onAppear { visibility.isVisible = true }
            .onDisappear { visibility.isVisible = false }
            .onGlobalFrameChanged {
                frame = $0
            }
    }

    func toLocalPoint(_ globalPoint: CGPoint) -> CGPoint {
        CGPoint(
            x: globalPoint.x - frame.minX,
            y: globalPoint.y - frame.minY
        )
    }
}

extension View {
    public func geometryActions(_ actions: PageGeometryActions) -> some View {
        modifier(PageGeometryActionsViewModifier(actions: actions))
    }

    public func collectGeometryActions(_ actions: Binding<[PageGeometryActions]>) -> some View {
        onPreferenceChange(PageGeometryActionsPreferenceKey.self) {
            actions.wrappedValue = $0
        }
    }
}
