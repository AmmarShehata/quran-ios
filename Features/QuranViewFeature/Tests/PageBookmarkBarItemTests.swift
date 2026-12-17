#if !QURAN_SYNC
import Localization
import QuranKit
import UIKit
import XCTest
@testable import QuranViewFeature

@MainActor
final class PageBookmarkBarItemTests: XCTestCase {
    // MARK: Internal

    // MARK: One page

    func test_bookmarkedPage_tintsTheButtonRed() {
        let item = item([true], defaultTintColor: .label)

        XCTAssertEqual(item.tintColor, .systemRed)
        XCTAssertEqual(item.accessibilityLabel, l("bookmarks.page.remove"))
    }

    func test_bookmarkedPage_onMac_colorsOnlyTheRibbon() {
        let item = item([true], isMac: true)

        XCTAssertNil(item.tintColor)
        XCTAssertEqual(item.image?.renderingMode, .alwaysOriginal)
    }

    func test_pageWithoutBookmark_takesTheDefaultTintAndActsOnATap() {
        let item = item([false], defaultTintColor: .label)

        XCTAssertEqual(item.tintColor, .label)
        XCTAssertEqual(item.accessibilityLabel, l("bookmarks.page.add"))
        XCTAssertNil(item.menu)
    }

    // MARK: A spread of two

    func test_spread_offersEachPageAndChecksTheBookmarkedOne() throws {
        let item = item([false, true])
        let actions = try actions(of: item)

        XCTAssertEqual(actions.map(\.title), [l("bookmarks.page.right"), l("bookmarks.page.left")])
        XCTAssertEqual(actions.map(\.state), [.off, .on])
        XCTAssertEqual(item.tintColor, .systemRed, "The ribbon fills when either page is bookmarked")
    }

    func test_spread_togglesOnlyThePickedPage() throws {
        var toggled: [Page] = []
        let left = try XCTUnwrap(actions(of: item([false, false]) { toggled.append($0) }).last)

        left.performWithSender(nil, target: nil)

        XCTAssertEqual(toggled, [pages[1]])
    }

    // MARK: Private

    private let pages = Array(Quran.hafsMadani1405.pages[2 ... 3])

    private func item(
        _ bookmarked: [Bool],
        defaultTintColor: UIColor? = nil,
        isMac: Bool = false,
        toggle: @escaping @MainActor (Page) -> Void = { _ in }
    ) -> UIBarButtonItem {
        let item = UIBarButtonItem.pageBookmark(showsMenu: bookmarked.count > 1) { }
        item.configurePageBookmark(
            zip(pages, bookmarked).map { ReaderPageBookmark(page: $0, isBookmarked: $1) },
            defaultTintColor: defaultTintColor,
            isMac: isMac,
            toggle: toggle
        )
        return item
    }

    private func actions(of item: UIBarButtonItem) throws -> [UIAction] {
        try XCTUnwrap(item.menu).children.compactMap { $0 as? UIAction }
    }
}
#endif
