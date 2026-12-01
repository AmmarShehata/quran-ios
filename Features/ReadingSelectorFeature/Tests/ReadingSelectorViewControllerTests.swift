//
//  ReadingSelectorViewControllerTests.swift
//
//
//  Created by Mohamed Afifi on 2026-12-01.
//

import Localization
import XCTest
@testable import ReadingSelectorFeature

final class ReadingSelectorViewControllerTests: XCTestCase {
    func test_iPad_usesNavigationPrompt() {
        XCTAssertEqual(ReadingSelectorHint.navigationPrompt(isMac: false), l("reading.selector.selection-description"))
        XCTAssertNil(ReadingSelectorHint.inlineHint(isMac: false))
    }

    func test_mac_usesInlineHint() {
        XCTAssertNil(ReadingSelectorHint.navigationPrompt(isMac: true))
        XCTAssertEqual(ReadingSelectorHint.inlineHint(isMac: true), l("reading.selector.selection-description"))
    }
}
