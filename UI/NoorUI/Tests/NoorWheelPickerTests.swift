//
//  NoorWheelPickerTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI
import XCTest
@testable import NoorUI

@MainActor
final class NoorWheelPickerTests: XCTestCase {
    func test_onMac_hasNoWheel() {
        // UIKit throws when a wheel joins a window optimized for Mac.
        XCTAssertFalse(containsWheel(isMac: true))
    }

    func test_offMac_isAWheel() {
        XCTAssertTrue(containsWheel(isMac: false))
    }

    // MARK: Private

    private func containsWheel(isMac: Bool) -> Bool {
        let picker = NoorWheelPicker(title: "Ayah", items: Array(1 ... 286), selection: .constant(255), isMac: isMac) {
            Text("\($0)")
        }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 150))
        window.rootViewController = UIHostingController(rootView: picker)
        window.isHidden = false
        addTeardownBlock { window.isHidden = true }
        window.layoutIfNeeded()
        return hasWheel(in: window)
    }

    private func hasWheel(in view: UIView) -> Bool {
        view is UIPickerView || view.subviews.contains(where: hasWheel)
    }
}
