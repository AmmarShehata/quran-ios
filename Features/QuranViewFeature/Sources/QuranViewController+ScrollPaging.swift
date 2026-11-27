//
//  QuranViewController+ScrollPaging.swift
//
//
//  Created by Ammar Shehata on 2026-11-27.
//

import UIKit

/// On Mac a scroll wheel or two-finger scroll over the mushaf turns one page per gesture.
/// A page taller than the window scrolls first; a gesture that starts at its edge turns the page.
extension QuranViewController: UIGestureRecognizerDelegate {
    // MARK: Internal

    func setUpScrollPaging() {
        guard ProcessInfo.processInfo.isMacCatalystApp else {
            return
        }
        let pan = UIPanGestureRecognizer(target: self, action: #selector(onScrollPaging(_:)))
        pan.allowedScrollTypesMask = .all
        pan.allowedTouchTypes = [] // Scrolls only, not clicks or drags.
        pan.delegate = self
        view.addGestureRecognizer(pan)
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    // MARK: Private

    @objc
    private func onScrollPaging(_ sender: UIPanGestureRecognizer) {
        switch sender.state {
        case .began:
            scrollPagingStart = (verticalScrollView(at: sender.location(in: view)), false)
        case .changed:
            let deltaY = sender.translation(in: view).y
            guard let start = scrollPagingStart, !start.turnedPage, abs(deltaY) > 10,
                  interactor.quranMode == .arabic, presentedViewController == nil
            else {
                return
            }
            // Content moving up means scrolling down, toward the next page.
            let next = deltaY < 0
            if let scrollView = start.scrollView, !scrollView.isAtVerticalEdge(towardEnd: next) {
                return
            }
            scrollPagingStart?.turnedPage = true
            if next {
                interactor.showNextPage()
            } else {
                interactor.showPreviousPage()
            }
        default:
            scrollPagingStart = nil
        }
    }

    /// The vertically scrollable view under `point`, such as a page taller than the window.
    private func verticalScrollView(at point: CGPoint) -> UIScrollView? {
        var candidate = view.hitTest(point, with: nil)
        while let current = candidate {
            if let scrollView = current as? UIScrollView,
               scrollView.contentSize.height > scrollView.bounds.height + 1
            {
                return scrollView
            }
            candidate = current.superview
        }
        return nil
    }
}

private extension UIScrollView {
    func isAtVerticalEdge(towardEnd: Bool) -> Bool {
        let insets = adjustedContentInset
        if towardEnd {
            return contentOffset.y + bounds.height >= contentSize.height + insets.bottom - 1
        }
        return contentOffset.y <= -insets.top + 1
    }
}
