//
//  SegmentedBarButtonItemTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import UIKit
import XCTest
@testable import NoorUI

@available(iOS 16.0, *)
@MainActor
final class SegmentedBarButtonItemTests: XCTestCase {
    // MARK: Internal

    func test_menu_listsSegmentsWithSelectedOneChecked() throws {
        let item = SegmentedBarButtonItem(segmentedControl: makeControl())

        XCTAssertEqual(try actions(of: item).map(\.title), ["First", "Second"])
        XCTAssertEqual(try actions(of: item).map(\.state), [.on, .off])
    }

    func test_choosingMenuEntry_selectsItsSegmentAndReportsIt() throws {
        let control = makeControl()
        var reported: [Int] = []
        control.addAction(UIAction { [unowned control] _ in reported.append(control.selectedSegmentIndex) }, for: .valueChanged)
        let item = SegmentedBarButtonItem(segmentedControl: control)

        try actions(of: item)[1].performWithSender(nil, target: nil)

        XCTAssertEqual(control.selectedSegmentIndex, 1)
        XCTAssertEqual(reported, [1])
        XCTAssertEqual(try actions(of: item).map(\.state), [.off, .on])
    }

    // MARK: Private

    private func makeControl() -> UISegmentedControl {
        let control = UISegmentedControl(items: ["First", "Second"])
        control.selectedSegmentIndex = 0
        return control
    }

    private func actions(of item: UIBarButtonItem) throws -> [UIAction] {
        let menu = try XCTUnwrap(item.menuRepresentation as? UIMenu)
        return menu.children.compactMap { $0 as? UIAction }
    }
}
