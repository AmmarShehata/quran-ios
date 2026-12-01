//
//  SettingsPaneTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import XCTest
@testable import SettingsFeature

final class SettingsPaneTests: XCTestCase {
    func test_macPanes_withoutAppIcon_dropsAppIcon() {
        XCTAssertEqual(
            SettingsPane.macPanes(isAppIconAvailable: false),
            [.general, .mushaf, .audio, .downloads, .translations, .diagnostics]
        )
        XCTAssertEqual(
            SettingsPane.macPanes(isAppIconAvailable: true),
            [.general, .appIcon, .mushaf, .audio, .downloads, .translations, .diagnostics]
        )
    }
}
