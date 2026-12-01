//
//  SettingsSceneTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import SettingsFeature
import XCTest
@testable import AppStructureFeature

@MainActor
final class SettingsSceneTests: XCTestCase {
    func test_activityRoundTrip_keepsPane() {
        for pane in SettingsPane.allCases {
            XCTAssertEqual(SettingsScene.pane(from: SettingsScene.activity(for: pane)), pane)
        }
    }

    func test_foreignActivity_hasNoPane() {
        XCTAssertNil(SettingsScene.pane(from: NSUserActivity(activityType: "other")))
    }

    func test_settingsActivity_isASettingsRequest() {
        XCTAssertTrue(SettingsScene.isSettingsRequest(activityTypes: ["com.quran.settings"]))
    }

    func test_restoredSession_isNotASettingsRequest() {
        XCTAssertFalse(SettingsScene.isSettingsRequest(activityTypes: []))
    }
}
