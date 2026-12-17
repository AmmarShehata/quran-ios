//
//  SegmentedBarButtonItem.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import UIKit

/// A segmented control in a bar. When the bar runs out of room, the menu that collects its items lists the segments
/// with a checkmark on the selected one; a plain custom view has no menu entry and would be out of reach.
@available(iOS 16.0, *)
public final class SegmentedBarButtonItem: UIBarButtonItem {
    // MARK: Lifecycle

    public init(segmentedControl: UISegmentedControl) {
        self.segmentedControl = segmentedControl
        super.init()
        customView = segmentedControl
        segmentedControl.addAction(
            UIAction { [weak self] _ in self?.updateMenuRepresentation() },
            for: .valueChanged
        )
        updateMenuRepresentation()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Private

    private let segmentedControl: UISegmentedControl

    private func updateMenuRepresentation() {
        let actions = (0 ..< segmentedControl.numberOfSegments).map { segment in
            UIAction(
                title: segmentedControl.titleForSegment(at: segment) ?? "",
                state: segment == segmentedControl.selectedSegmentIndex ? .on : .off
            ) { [weak self] _ in
                self?.select(segment)
            }
        }
        menuRepresentation = UIMenu(options: [.displayInline, .singleSelection], children: actions)
    }

    /// Selects the segment as if it was clicked.
    private func select(_ segment: Int) {
        segmentedControl.selectedSegmentIndex = segment
        segmentedControl.sendActions(for: .valueChanged)
    }
}
