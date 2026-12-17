//
//  NoorWheelPickerRowTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI
import XCTest
@testable import NoorUI

@MainActor
final class NoorWheelPickerRowTests: XCTestCase {
    func test_onMac_showsAPopUpButtonInsteadOfTheWheel() {
        let popUps = popUpButtons(in: NoorWheelPickerRow(
            title: "Repeat Count",
            items: [1, 2, 3],
            selection: .constant(2),
            isMac: true
        ) { count in
            Text("\(count)×")
        })

        XCTAssertEqual(popUps.count, 1)
    }

    func test_offMac_showsNoPopUpButton() {
        let popUps = popUpButtons(in: NoorWheelPickerRow(
            title: "Repeat Count",
            items: [1, 2, 3],
            selection: .constant(2),
            isMac: false
        ) { count in
            Text("\(count)×")
        })

        XCTAssertEqual(popUps.count, 0)
    }

    // MARK: Private

    private func popUpButtons(in row: some View) -> [UIButton] {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 100))
        window.rootViewController = UIHostingController(rootView: row)
        window.isHidden = false
        addTeardownBlock { window.isHidden = true }
        window.layoutIfNeeded()
        return buttons(in: window).filter { $0.menu != nil }
    }

    private func buttons(in view: UIView) -> [UIButton] {
        view.subviews.flatMap { subview in
            (subview as? UIButton).map { [$0] } ?? buttons(in: subview)
        }
    }
}
