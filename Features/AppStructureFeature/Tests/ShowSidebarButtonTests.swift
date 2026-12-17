//
//  ShowSidebarButtonTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import UIKit
import XCTest
@testable import AppStructureFeature

@available(iOS 18.0, *)
@MainActor
final class ShowSidebarButtonTests: XCTestCase {
    // MARK: Internal

    override func setUp() async throws {
        sort = UIBarButtonItem(title: "Sort")
        home.navigationItem.leftBarButtonItem = sort
        tabBarController.viewControllers = [home, bookmarks].map { UINavigationController(rootViewController: $0) }
        button = ShowSidebarButton(tabBarController: tabBarController)
    }

    func test_hiddenSidebar_putsButtonFirstInEverySection() {
        button.setShown(true)

        XCTAssertEqual(home.navigationItem.leftBarButtonItems?.count, 2)
        XCTAssertIdentical(home.navigationItem.leftBarButtonItems?.last, sort)
        XCTAssertEqual(bookmarks.navigationItem.leftBarButtonItems?.count, 1)
        XCTAssertEqual(bookmarks.navigationItem.leftBarButtonItem?.accessibilityLabel, "Show Sidebar")
    }

    func test_hidingTwice_keepsOneButton() {
        button.setShown(true)
        button.setShown(true)

        XCTAssertEqual(home.navigationItem.leftBarButtonItems?.count, 2)
    }

    func test_shownSidebar_leavesOnlyTheSectionsOwnItems() {
        button.setShown(true)
        button.setShown(false)

        XCTAssertEqual(home.navigationItem.leftBarButtonItems, [sort])
        XCTAssertEqual(bookmarks.navigationItem.leftBarButtonItems ?? [], [])
    }

    func test_sectionReplacingItsItems_keepsButtonFirst() {
        button.setShown(true)
        let replacement = UIBarButtonItem(title: "Info")

        bookmarks.navigationItem.leftBarButtonItem = replacement
        XCTAssertEqual(bookmarks.navigationItem.leftBarButtonItems?.count, 2)
        XCTAssertIdentical(bookmarks.navigationItem.leftBarButtonItems?.last, replacement)

        bookmarks.navigationItem.leftBarButtonItem = nil
        XCTAssertEqual(bookmarks.navigationItem.leftBarButtonItems?.count, 1)
    }

    func test_sectionReplacingItsItemsAgain_dropsThePreviousOnes() {
        button.setShown(true)
        let replacements = (0 ..< 3).map { UIBarButtonItem(title: "Info \($0)") }

        for replacement in replacements {
            home.navigationItem.leftBarButtonItem = replacement
        }
        XCTAssertEqual(home.navigationItem.leftBarButtonItems?.count, 2)
        XCTAssertIdentical(home.navigationItem.leftBarButtonItems?.last, replacements[2])

        button.setShown(false)
        XCTAssertEqual(home.navigationItem.leftBarButtonItems, [replacements[2]])
    }

    func test_sectionReplacingItsItemsAfterSidebarIsBack_hasNoButton() {
        button.setShown(true)
        button.setShown(false)
        let replacement = UIBarButtonItem(title: "Info")

        bookmarks.navigationItem.leftBarButtonItem = replacement

        XCTAssertEqual(bookmarks.navigationItem.leftBarButtonItems, [replacement])
    }

    // MARK: Private

    private let tabBarController = UITabBarController()
    private let home = UIViewController()
    private let bookmarks = UIViewController()
    private var sort: UIBarButtonItem!
    private var button: ShowSidebarButton!
}
