//
//  MainSceneGuardTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import XCTest
@testable import AppStructureFeature

final class MainSceneGuardTests: XCTestCase {
    func test_duplicateMainScene_isRefused() {
        XCTAssertTrue(MainSceneGuard.isDuplicate(
            connectingConfigurationName: "Default Configuration",
            otherConnectedConfigurationNames: ["Default Configuration"]
        ))
    }

    func test_mainSceneBesideSettings_isAllowed() {
        XCTAssertFalse(MainSceneGuard.isDuplicate(
            connectingConfigurationName: "Default Configuration",
            otherConnectedConfigurationNames: ["Settings Configuration"]
        ))
    }

    func test_firstMainScene_isAllowed() {
        XCTAssertFalse(MainSceneGuard.isDuplicate(
            connectingConfigurationName: "Default Configuration",
            otherConnectedConfigurationNames: []
        ))
    }

    func test_settingsScene_isNeverADuplicate() {
        XCTAssertFalse(MainSceneGuard.isDuplicate(
            connectingConfigurationName: "Settings Configuration",
            otherConnectedConfigurationNames: ["Default Configuration"]
        ))
    }

    func test_onlySettingsOpen_needsAMainScene() {
        XCTAssertTrue(MainSceneGuard.needsMainScene(openConfigurationNames: ["Settings Configuration"]))
    }

    func test_mainSceneOpen_needsNoMainScene() {
        XCTAssertFalse(MainSceneGuard.needsMainScene(openConfigurationNames: ["Settings Configuration", "Default Configuration"]))
    }
}
