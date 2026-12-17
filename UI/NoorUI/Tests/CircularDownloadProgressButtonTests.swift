//
//  CircularDownloadProgressButtonTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import UIKit
import XCTest
@testable import NoorUI

@available(iOS 17.0, *)
@MainActor
final class CircularDownloadProgressButtonTests: XCTestCase {
    func test_mac_highlightsOnlyWhilePointerIsOver() {
        let button = makeButton(isMac: true)
        XCTAssertTrue(button.hoverView.isHidden)

        button.onHover(FakeHoverRecognizer(.began))
        XCTAssertFalse(button.hoverView.isHidden)
        button.onHover(FakeHoverRecognizer(.changed))
        XCTAssertFalse(button.hoverView.isHidden)

        button.onHover(FakeHoverRecognizer(.ended))
        XCTAssertTrue(button.hoverView.isHidden)
    }

    func test_mac_highlightIsCenteredCircle() {
        let button = makeButton(isMac: true)
        button.frame = CGRect(x: 0, y: 0, width: 60, height: 40)
        button.layoutIfNeeded()

        XCTAssertEqual(button.hoverView.frame, CGRect(x: 10, y: 0, width: 40, height: 40))
        XCTAssertEqual(button.hoverView.layer.cornerRadius, 20)
    }

    func test_otherDevices_haveNoHover() {
        let button = makeButton(isMac: false)

        XCTAssertNil(button.hoverView.superview)
        XCTAssertFalse(button.gestureRecognizers?.contains { $0 is UIHoverGestureRecognizer } ?? false)
    }

    private func makeButton(isMac: Bool) -> CircularDownloadProgressButton {
        CircularDownloadProgressButton(cancel: UIAction { _ in }, isMac: isMac)
    }
}

private final class FakeHoverRecognizer: UIHoverGestureRecognizer {
    init(_ state: UIGestureRecognizer.State) {
        fakeState = state
        super.init(target: nil, action: nil)
    }

    override var state: UIGestureRecognizer.State {
        get { fakeState }
        set { fakeState = newValue }
    }

    private var fakeState: UIGestureRecognizer.State
}
