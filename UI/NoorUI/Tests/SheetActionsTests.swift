import UIKit
import XCTest
@testable import NoorUI

@MainActor
final class SheetActionsTests: XCTestCase {
    func test_close_offMac_setsLeadingCloseItem() {
        let controller = UIViewController()

        controller.setSheetDismissAction(.close, isMac: false) { }

        XCTAssertEqual(controller.navigationItem.leftBarButtonItem?.tintColor, .label)
        XCTAssertNil(controller.navigationItem.rightBarButtonItem)
        XCTAssertTrue(controller.children.isEmpty)
        XCTAssertTrue((controller.keyCommands ?? []).isEmpty)
    }

    func test_done_offMac_setsTrailingDoneItem() {
        let controller = UIViewController()

        controller.setSheetDismissAction(.done, isMac: false) { }

        XCTAssertNotNil(controller.navigationItem.rightBarButtonItem)
        XCTAssertNil(controller.navigationItem.rightBarButtonItem?.tintColor)
        XCTAssertNil(controller.navigationItem.leftBarButtonItem)
    }

    func test_onMac_replacesBarItemsWithFooter() {
        let controller = UIViewController()

        controller.setSheetDismissAction(.close, isMac: true) { }

        XCTAssertNil(controller.navigationItem.leftBarButtonItem)
        XCTAssertNil(controller.navigationItem.rightBarButtonItem)
        XCTAssertEqual(controller.children.count, 1)
        XCTAssertTrue(controller.children.first is MacSheetFooterHostingController)
        XCTAssertTrue(controller.children.first?.view.isDescendant(of: controller.view) ?? false)
    }

    func test_onMac_escapeAndReturnRunTheAction() {
        let controller = UIViewController()
        var count = 0

        controller.setSheetDismissAction(.close, isMac: true) { count += 1 }

        let commands = controller.keyCommands ?? []
        XCTAssertEqual(commands.map(\.input), [UIKeyCommand.inputEscape, "\r"])
        XCTAssertEqual(commands.map(\.modifierFlags), [[], []])
        for command in commands {
            controller.perform(command.action, with: command)
        }
        XCTAssertEqual(count, 2)
    }

    func test_onMac_commandReturnKey_bindsCommandReturnOnly() {
        let controller = UIViewController()

        controller.setSheetDismissAction(.done, confirmKey: .commandReturn, isMac: true) { }

        let commands = controller.keyCommands ?? []
        let returnCommand = commands.first { $0.input == "\r" }
        XCTAssertEqual(returnCommand?.modifierFlags, .command)
        XCTAssertFalse(commands.contains { $0.input == "\r" && $0.modifierFlags.isEmpty })
    }

    func test_onMac_secondCallReplacesTheFooter() {
        let controller = UIViewController()
        var first = 0
        var second = 0

        controller.setSheetDismissAction(.close, isMac: true) { first += 1 }
        controller.setSheetDismissAction(.close, isMac: true) { second += 1 }

        XCTAssertEqual(controller.children.count, 1)
        XCTAssertEqual(controller.keyCommands?.count, 2)
        let escape = controller.keyCommands?.first { $0.input == UIKeyCommand.inputEscape }
        controller.perform(escape?.action, with: escape)
        XCTAssertEqual(first, 0)
        XCTAssertEqual(second, 1)
    }

    func test_onMac_insetsSafeAreaByFooterHeight() throws {
        let controller = UIViewController()

        controller.setSheetDismissAction(.close, isMac: true) { }
        controller.view.frame = CGRect(x: 0, y: 0, width: 400, height: 600)
        controller.view.layoutIfNeeded()

        let footer = try XCTUnwrap(controller.children.first?.view)
        XCTAssertGreaterThan(controller.additionalSafeAreaInsets.bottom, 0)
        XCTAssertEqual(controller.additionalSafeAreaInsets.bottom, footer.frame.height, accuracy: 0.5)
    }
}
