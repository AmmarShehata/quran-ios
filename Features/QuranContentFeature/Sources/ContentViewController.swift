//
//  ContentViewController.swift
//  Quran
//
//  Created by Afifi, Mohamed on 9/1/19.
//  Copyright © 2019 Quran.com. All rights reserved.
//

import NoorUI
import QuranKit
import QuranPagesFeature
import QuranTextKit
import SwiftUI
import UIKit
import UIx

public final class ContentViewController: UIViewController, UIGestureRecognizerDelegate {
    // MARK: Lifecycle

    public init(viewModel: ContentViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: Public

    /// What the pages show in the window's vertical-bar column.
    public var verticalBarContent = VerticalBarContent() {
        didSet {
            if verticalBarContent != oldValue {
                pagesController?.rootView.verticalBarContent = verticalBarContent
            }
        }
    }

    override public func viewDidLoad() {
        super.viewDidLoad()
        #if QURAN_SYNC
        viewModel.menuSourceView = view
        #endif
        setUpGesture()
        setUpPagesView()
    }

    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    public func word(at point: CGPoint) -> Word? {
        let actions = viewModel.geometryActions
        for action in actions {
            if let word = action.word(point) {
                return word
            }
        }
        return nil
    }

    /// The frame of `word`, in window coordinates, if a visible page shows it.
    public func frame(of word: Word) -> CGRect? {
        viewModel.geometryActions.lazy.compactMap { $0.wordFrame(word) }.first
    }

    /// The verse at `point`, in window coordinates.
    public func verse(at point: CGPoint) -> AyahNumber? {
        let actions = viewModel.geometryActions
        for action in actions {
            if let verse = action.verse(point) {
                return verse
            }
        }
        return nil
    }

    // MARK: Internal

    @objc
    func onViewPanned(_ gesture: UIPanGestureRecognizer) {
        if gesture.state == .began {
            viewModel.onUserWillBeginDragScroll()
        }
    }

    // MARK: Private

    private let viewModel: ContentViewModel
    private var pagesController: UIHostingController<PagesRootView>?

    private func setUpPagesView() {
        let pagesView = PagesRootView(viewModel: viewModel, verticalBarContent: verticalBarContent)
        let pagingController = UIHostingController(rootView: pagesView)
        pagesController = pagingController
        addFullScreenChild(pagingController)
    }

    // MARK: - Gestures

    private func setUpGesture() {
        if ProcessInfo.processInfo.isMacCatalystApp {
            // On Mac a right-click opens the verse menu. Mac delivers right-clicks to context menu
            // interactions, not to tap gestures.
            view.addInteraction(UIContextMenuInteraction(delegate: self))
            // Dragging across verses selects them and double-clicking one plays it, so there's no long press.
            let drag = UIPanGestureRecognizer(target: self, action: #selector(onVersesDragged(_:)))
            drag.delegate = self
            view.addGestureRecognizer(drag)
            let doubleClick = UITapGestureRecognizer(target: self, action: #selector(onDoubleClick(_:)))
            doubleClick.numberOfTapsRequired = 2
            view.addGestureRecognizer(doubleClick)
        } else {
            // Long press gesture on verses to select
            view.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(onLongPress(_:))))
        }

        // dismiss bars when view is panned
        let pan = UIPanGestureRecognizer(target: self, action: #selector(onViewPanned(_:)))
        pan.delegate = self
        view.addGestureRecognizer(pan)
    }

    /// Selects the verses from where the drag began to the one under the pointer, and opens the menu on release.
    @objc
    private func onVersesDragged(_ sender: UIPanGestureRecognizer) {
        guard let targetView = sender.view else {
            return
        }
        let point = sender.location(in: targetView)
        switch sender.state {
        case .began:
            // The drag begins once the pointer has moved, so select from where the button went down.
            let translation = sender.translation(in: targetView)
            let start = CGPoint(x: point.x - translation.x, y: point.y - translation.y)
            if let verse = verse(at: targetView.convert(start, to: targetView.window)) {
                viewModel.onViewLongPressStarted(at: start, sourceView: targetView, verse: verse)
            }
        case .changed:
            if let verse = verse(at: targetView.convert(point, to: targetView.window)) {
                viewModel.onViewLongPressChanged(to: point, verse: verse)
            }
        case .ended:
            viewModel.onViewLongPressEnded()
        default:
            viewModel.onViewLongPressCancelled()
        }
    }

    @objc
    private func onDoubleClick(_ sender: UITapGestureRecognizer) {
        guard let targetView = sender.view,
              let verse = verse(at: targetView.convert(sender.location(in: targetView), to: targetView.window))
        else {
            return
        }
        viewModel.onVerseDoubleClicked(verse)
    }

    @objc
    private func onLongPress(_ sender: UILongPressGestureRecognizer) {
        guard let targetView = sender.view else {
            return
        }

        let point = sender.location(in: targetView)
        let globalPoint = targetView.convert(point, to: targetView.window)

        switch sender.state {
        case .began:
            if let verse = verse(at: globalPoint) {
                viewModel.onViewLongPressStarted(at: point, sourceView: targetView, verse: verse)
            }
        case .changed:
            if let verse = verse(at: globalPoint) {
                viewModel.onViewLongPressChanged(to: point, verse: verse)
            }
        case .ended:
            viewModel.onViewLongPressEnded()
        default:
            viewModel.onViewLongPressCancelled()
        }
    }
}

private struct PagesRootView: View {
    let viewModel: ContentViewModel
    var verticalBarContent: VerticalBarContent

    var body: some View {
        PagesView(viewModel: viewModel)
            .environment(\.verticalBarContent, verticalBarContent)
    }
}

extension ContentViewController: UIContextMenuInteractionDelegate {
    /// Opens the app's own verse menu at a right-click and shows no system menu.
    public func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        configurationForMenuAtLocation location: CGPoint
    ) -> UIContextMenuConfiguration? {
        if let targetView = interaction.view,
           let verse = verse(at: targetView.convert(location, to: targetView.window))
        {
            viewModel.onViewLongPressStarted(at: location, sourceView: targetView, verse: verse)
            viewModel.onViewLongPressEnded()
        }
        return nil
    }
}
