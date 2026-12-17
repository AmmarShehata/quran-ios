//
//  MacRowReorder.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI
import UIKit

extension View {
    /// On Mac, lets the pointer drag a movable list row to a new place. SwiftUI's own drag, a Mac drag
    /// and drop, lifts the row but doesn't drop it in a sheet, such as the reader's Translations.
    @ViewBuilder
    func macRowReorder(isEnabled: Bool) -> some View {
        if isEnabled, ProcessInfo.processInfo.isMacCatalystApp {
            background(MacRowReorderInstaller().accessibilityHidden(true))
        } else {
            self
        }
    }
}

/// Adds one reordering gesture to the list around the row.
private struct MacRowReorderInstaller: UIViewRepresentable {
    final class InstallerView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            var ancestor = superview
            while let view = ancestor, !(view is UICollectionView) {
                ancestor = view.superview
            }
            if let list = ancestor as? UICollectionView {
                MacRowReorderGestureRecognizer.install(in: list)
            }
        }
    }

    func makeUIView(context: Context) -> InstallerView {
        let view = InstallerView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: InstallerView, context: Context) {}
}

/// Moves a row with the pointer, up and down within its section.
final class MacRowReorderGestureRecognizer: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    // MARK: Lifecycle

    private init(list: UICollectionView) {
        self.list = list
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(panned))
        delegate = self
    }

    // MARK: Internal

    static func install(in list: UICollectionView) {
        list.dragInteractionEnabled = false
        if list.gestureRecognizers?.contains(where: { $0 is Self }) != true {
            list.addGestureRecognizer(MacRowReorderGestureRecognizer(list: list))
        }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        movableRow(at: startLocation) != nil
    }

    /// Picks up the row at `location`, or does nothing if it can't move.
    func begin(at location: CGPoint) {
        guard let list, let indexPath = movableRow(at: location), let center = list.cellForItem(at: indexPath)?.center else {
            return
        }
        if list.beginInteractiveMovementForItem(at: indexPath) {
            grab = Grab(x: center.x, offset: center.y - location.y, range: centers(inSectionOf: indexPath, in: list))
        }
    }

    func move(to location: CGPoint) {
        guard let grab else {
            return
        }
        list?.updateInteractiveMovementTargetPosition(CGPoint(x: grab.x, y: min(max(location.y + grab.offset, grab.range.lowerBound), grab.range.upperBound)))
    }

    func end() {
        if grab != nil {
            list?.endInteractiveMovement()
            grab = nil
        }
    }

    // MARK: Private

    private struct Grab {
        /// The row's horizontal center.
        let x: CGFloat
        /// How far the row's center was from the pointer when picked up.
        let offset: CGFloat
        /// From the center of the section's first row to its last one's. Past them, the list would put the row back.
        let range: ClosedRange<CGFloat>
    }

    private weak var list: UICollectionView?
    private var grab: Grab?

    /// Where the pointer went down, before it moved far enough to start a drag.
    private var startLocation: CGPoint {
        let location = location(in: list)
        let translation = translation(in: list)
        return CGPoint(x: location.x - translation.x, y: location.y - translation.y)
    }

    private func centers(inSectionOf indexPath: IndexPath, in list: UICollectionView) -> ClosedRange<CGFloat> {
        let last = IndexPath(item: list.numberOfItems(inSection: indexPath.section) - 1, section: indexPath.section)
        let first = IndexPath(item: 0, section: indexPath.section)
        let centers = [first, indexPath, last].compactMap { list.layoutAttributesForItem(at: $0)?.center.y }
        return (centers.min() ?? -.infinity) ... (centers.max() ?? .infinity)
    }

    private func movableRow(at location: CGPoint) -> IndexPath? {
        guard let list, let indexPath = list.indexPathForItem(at: location),
              list.dataSource?.collectionView?(list, canMoveItemAt: indexPath) == true
        else {
            return nil
        }
        return indexPath
    }

    @objc
    private func panned() {
        switch state {
        case .began:
            begin(at: startLocation)
            move(to: location(in: list))
        case .changed:
            move(to: location(in: list))
        case .ended:
            end()
        case .cancelled, .failed:
            if grab != nil {
                list?.cancelInteractiveMovement()
                grab = nil
            }
        default:
            break
        }
    }
}
