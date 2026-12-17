//
//  SidebarFoldTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import XCTest
@testable import AppStructureFeature

final class SidebarFoldTests: XCTestCase {
    func test_wideWindow_followsTheUser() {
        var fold = SidebarFold(isFoldedByUser: false)
        fold.setWindowWidth(1000)
        XCTAssertFalse(fold.isFolded)

        fold.toggle()

        XCTAssertTrue(fold.isFolded)
        XCTAssertTrue(fold.isFoldedByUser)
    }

    func test_narrowWindow_foldsUntilItsWideAgain() {
        var fold = SidebarFold(isFoldedByUser: false)

        fold.setWindowWidth(699)
        XCTAssertTrue(fold.isFolded)
        XCTAssertFalse(fold.isFoldedByUser)

        fold.setWindowWidth(700)
        XCTAssertFalse(fold.isFolded)
    }

    func test_expandingInNarrowWindow_lastsWhileItStaysNarrow() {
        var fold = SidebarFold(isFoldedByUser: false)
        fold.setWindowWidth(600)

        fold.toggle()
        fold.setWindowWidth(500)
        XCTAssertFalse(fold.isFolded)

        fold.setWindowWidth(1000)
        fold.setWindowWidth(600)
        XCTAssertTrue(fold.isFolded)
    }

    func test_sidebarFoldedByUser_staysFoldedAfterNarrowWindowExpandedIt() {
        var fold = SidebarFold(isFoldedByUser: true)
        fold.setWindowWidth(600)
        fold.toggle()
        XCTAssertFalse(fold.isFolded)

        fold.setWindowWidth(1000)

        XCTAssertTrue(fold.isFolded)
    }
}
