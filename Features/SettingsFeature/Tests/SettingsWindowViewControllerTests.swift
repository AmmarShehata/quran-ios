//
//  SettingsWindowViewControllerTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import UIKit
import XCTest
@testable import SettingsFeature

@MainActor
final class SettingsWindowViewControllerTests: XCTestCase {
    func test_select_showsThatPane() {
        let viewController = makeViewController(panes: [.general, .mushaf, .translations])

        viewController.select(.translations)

        XCTAssertEqual(viewController.selectedIndex, 2)
    }

    func test_selectMissingPane_keepsSelection() {
        let viewController = makeViewController(panes: [.general, .mushaf, .translations])
        viewController.select(.mushaf)

        viewController.select(.appIcon)

        XCTAssertEqual(viewController.selectedIndex, 1)
    }

    // MARK: Private

    private func makeViewController(panes: [SettingsPane]) -> SettingsWindowViewController {
        SettingsWindowViewController(
            panes: panes,
            viewControllers: panes.map { _ in UINavigationController(rootViewController: UIViewController()) }
        )
    }
}
