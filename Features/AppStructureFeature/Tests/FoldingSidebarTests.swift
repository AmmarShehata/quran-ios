//
//  FoldingSidebarTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import UIKit
import XCTest
@testable import AppStructureFeature

@available(iOS 18.0, *)
@MainActor
final class FoldingSidebarTests: XCTestCase {
    // MARK: Internal

    override func setUp() async throws {
        SidebarPreferences.shared.isFolded = false
        tabBarController.viewControllers = [UIViewController(), UIViewController()]
        sidebar = makeSidebar()
        sidebar.setWindowWidth(1000)
    }

    override func tearDown() async throws {
        SidebarPreferences.shared.isFolded = false
    }

    func test_folding_makesRoomForTheRailInEverySection() {
        sidebar.toggle()
        XCTAssertEqual(insets, [SidebarRail.width, SidebarRail.width])

        sidebar.toggle()
        XCTAssertEqual(insets, [0, 0])
    }

    func test_folding_isRememberedForTheNextLaunch() {
        sidebar.toggle()

        XCTAssertTrue(makeSidebar().isFolded)
    }

    func test_narrowWindow_foldsWithoutRememberingIt() {
        sidebar.setWindowWidth(500)

        XCTAssertEqual(insets, [SidebarRail.width, SidebarRail.width])
        XCTAssertFalse(SidebarPreferences.shared.isFolded)
    }

    func test_reading_leavesNoRoomForTheRail() {
        sidebar.toggle()

        sidebar.isReading = true
        XCTAssertEqual(insets, [0, 0])

        sidebar.isReading = false
        XCTAssertEqual(insets, [SidebarRail.width, SidebarRail.width])
    }

    func test_draggingTheEdge_foldsOnlyWellPastTheMinimumWidth() {
        sidebar.beginEdgeDrag()
        sidebar.dragEdge(to: 190)
        sidebar.dragEdge(to: 130)
        XCTAssertFalse(sidebar.isFolded)

        sidebar.dragEdge(to: 100)
        sidebar.dragEdge(to: 20)
        XCTAssertTrue(sidebar.isFolded)
    }

    func test_draggingTheRailsEdgeOutward_expands() {
        sidebar.toggle()
        sidebar.beginEdgeDrag()

        sidebar.dragEdge(to: 110)
        XCTAssertTrue(sidebar.isFolded)

        sidebar.dragEdge(to: 130)
        sidebar.dragEdge(to: 300)
        XCTAssertFalse(sidebar.isFolded)
    }

    func test_draggingTheRailsEdge_foldsAndExpandsWithinOneDrag() {
        sidebar.toggle()
        sidebar.beginEdgeDrag()

        sidebar.dragEdge(to: 200)
        XCTAssertFalse(sidebar.isFolded)
        sidebar.dragEdge(to: 90)
        XCTAssertTrue(sidebar.isFolded)
        sidebar.dragEdge(to: 200)
        XCTAssertFalse(sidebar.isFolded)
    }

    func test_draggingWhileReading_changesNothing() {
        sidebar.isReading = true
        sidebar.beginEdgeDrag()

        sidebar.dragEdge(to: 20)

        XCTAssertFalse(sidebar.isFolded)
    }

    // MARK: Private

    private let tabBarController = UITabBarController()
    private var sidebar: FoldingSidebar!

    private var insets: [CGFloat] {
        tabBarController.viewControllers?.map(\.additionalSafeAreaInsets.left) ?? []
    }

    private func makeSidebar() -> FoldingSidebar {
        FoldingSidebar(tabBarController: tabBarController, select: { _ in }, openSettings: {})
    }
}
