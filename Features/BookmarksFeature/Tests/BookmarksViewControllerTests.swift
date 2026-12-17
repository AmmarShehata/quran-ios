#if !QURAN_SYNC
import AnalyticsFake
import AnnotationsService
import Combine
import Localization
import PageBookmarkPersistence
import QuranAnnotations
import QuranKit
import QuranResources
import QuranTextKit
import UIKit
import XCTest
@testable import BookmarksFeature

@MainActor
final class BookmarksViewControllerTests: XCTestCase {
    func test_onMac_withBookmarks_putsDeleteAllInTheOverflowMenu() async throws {
        let viewModel = makeViewModel()
        let viewController = BookmarksViewController(viewModel: viewModel, isMac: true)

        viewModel.bookmarks = [PageBookmark(page: Quran.hafsMadani1405.pages[0], creationDate: Date())]
        await drainMainQueue()

        let items = viewController.navigationItem.rightBarButtonItems ?? []
        XCTAssertEqual(items.count, 1, "Only the overflow menu, no Edit")
        let menu = try XCTUnwrap(items.first?.menu)
        XCTAssertEqual(menu.children.map(\.title), [l("bookmarks.delete-all")])
        XCTAssertNotEqual(viewController.navigationItem.leftBarButtonItem?.title, l("bookmarks.delete-all"))
    }

    func test_onMac_withoutBookmarks_hasNoOverflowMenu() async {
        let viewModel = makeViewModel()
        let viewController = BookmarksViewController(viewModel: viewModel, isMac: true)

        viewModel.bookmarks = [PageBookmark(page: Quran.hafsMadani1405.pages[0], creationDate: Date())]
        await drainMainQueue()
        viewModel.bookmarks = []
        await drainMainQueue()

        XCTAssertEqual(viewController.navigationItem.rightBarButtonItems ?? [], [])
    }

    // MARK: Private

    private func makeViewModel() -> BookmarksViewModel {
        BookmarksViewModel(
            analytics: AnalyticsLibrarySpy(),
            service: PageBookmarkService(persistence: NoopPageBookmarkPersistence()),
            textService: QuranTextDataService(databasesURL: FileManager.default.temporaryDirectory, quranFileURL: QuranResources.quranUthmaniV2Database),
            navigateTo: { _ in }
        )
    }

    /// The view controller updates its items on the main-queue turn after the view model changes.
    private func drainMainQueue() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
    }
}

private struct NoopPageBookmarkPersistence: PageBookmarkPersistence {
    func pageBookmarks() -> AnyPublisher<[PageBookmarkPersistenceModel], Never> {
        Just([]).eraseToAnyPublisher()
    }

    func insertPageBookmark(at _: Page) async throws {}
    func removePageBookmarks(at _: Set<Page>) async throws {}
    func removeAllPageBookmarks() async throws {}
}
#endif
