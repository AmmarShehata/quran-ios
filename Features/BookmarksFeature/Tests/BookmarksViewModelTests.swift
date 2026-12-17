#if !QURAN_SYNC
import AnalyticsFake
import AnnotationsService
import Combine
import Foundation
import PageBookmarkPersistence
import QuranAnnotations
import QuranKit
import QuranResources
import QuranTextKit
import XCTest
@testable import BookmarksFeature

@MainActor
final class BookmarksViewModelTests: XCTestCase {
    // MARK: Internal

    func test_deleteItem_removesBookmarkPage() async throws {
        let persistence = PageBookmarkPersistenceSpy()
        let sut = makeSUT(persistence: persistence)
        let bookmark = PageBookmark(page: Quran.hafsMadani1405.pages[0], creationDate: Date())
        sut.bookmarks = [bookmark]

        let operation = try XCTUnwrap(sut.deleteItem(bookmark))

        XCTAssertTrue(sut.bookmarks.isEmpty)
        await operation()
        XCTAssertEqual(persistence.removedPages, [bookmark.page])
        XCTAssertNil(sut.error)
    }

    func test_deleteItem_ignoresDuplicateRequestWhileDeletionIsInProgress() async throws {
        let persistence = PageBookmarkPersistenceSpy()
        persistence.suspendRemoval = true
        let sut = makeSUT(persistence: persistence)
        let bookmark = PageBookmark(page: Quran.hafsMadani1405.pages[0], creationDate: Date())
        sut.bookmarks = [bookmark]

        let operation = try XCTUnwrap(sut.deleteItem(bookmark))
        let duplicateOperation = sut.deleteItem(bookmark)
        let task = Task { await operation() }
        await fulfillment(of: [persistence.removeExpectation])

        XCTAssertNil(duplicateOperation)
        XCTAssertEqual(persistence.removedPages, [bookmark.page])
        persistence.resumeRemoval()
        await task.value
    }

    func test_deleteItem_restoresBookmarkWhenPersistenceFails() async throws {
        let persistence = PageBookmarkPersistenceSpy()
        persistence.removeError = TestError.expected
        let sut = makeSUT(persistence: persistence)
        let bookmark = PageBookmark(page: Quran.hafsMadani1405.pages[0], creationDate: Date())
        sut.bookmarks = [bookmark]

        let operation = try XCTUnwrap(sut.deleteItem(bookmark))
        XCTAssertTrue(sut.bookmarks.isEmpty)

        await operation()

        XCTAssertEqual(sut.bookmarks, [bookmark])
        XCTAssertNotNil(sut.error)
    }

    func test_navigateToBookmark_navigatesToPage() {
        let page = Quran.hafsMadani1405.pages[269]
        let bookmark = PageBookmark(page: page, creationDate: .distantPast)
        var navigatedPage: Page?
        let sut = makeSUT(navigateTo: { navigatedPage = $0 })

        sut.navigateTo(bookmark)

        XCTAssertEqual(navigatedPage, page)
    }

    func test_start_showingPageOpenings_loadsEachPagesFirstAyah() async throws {
        let page = Quran.hafsMadani1405.pages[0]
        let persistence = PageBookmarkPersistenceSpy()
        persistence.storedBookmarks = [PageBookmarkPersistenceModel(page: page, creationDate: Date())]
        let sut = makeSUT(persistence: persistence, showsPageOpenings: true)
        let loaded = expectation(description: "Loads the opening")
        let observation = sut.$pageOpenings.first { !$0.isEmpty }.sink { _ in loaded.fulfill() }
        let task = Task { await sut.start() }
        defer {
            task.cancel()
            observation.cancel()
        }

        await fulfillment(of: [loaded], timeout: 5)

        let textService = QuranTextDataService(databasesURL: FileManager.default.temporaryDirectory, quranFileURL: QuranResources.quranUthmaniV2Database)
        let expected = try await textService.numberedArabicText(for: [page.firstVerse])
        XCTAssertEqual(Array(sut.pageOpenings.values), [expected])
    }

    // MARK: Private

    private func makeSUT(
        persistence: PageBookmarkPersistenceSpy = PageBookmarkPersistenceSpy(),
        showsPageOpenings: Bool = false,
        navigateTo: @escaping (Page) -> Void = { _ in }
    ) -> BookmarksViewModel {
        let service = PageBookmarkService(persistence: persistence)
        return BookmarksViewModel(
            analytics: AnalyticsLibrarySpy(),
            service: service,
            textService: QuranTextDataService(databasesURL: FileManager.default.temporaryDirectory, quranFileURL: QuranResources.quranUthmaniV2Database),
            showsPageOpenings: showsPageOpenings,
            navigateTo: navigateTo
        )
    }
}

private final class PageBookmarkPersistenceSpy: PageBookmarkPersistence {
    let removeExpectation = XCTestExpectation(description: "Remove bookmark")
    var storedBookmarks: [PageBookmarkPersistenceModel] = []
    var removedPages: [Page] = []
    var removeError: Error?
    var suspendRemoval = false

    private var removalContinuation: CheckedContinuation<Void, Never>?

    func pageBookmarks() -> AnyPublisher<[PageBookmarkPersistenceModel], Never> {
        Just(storedBookmarks).eraseToAnyPublisher()
    }

    func insertPageBookmark(at _: Page) async throws {}
    func removePageBookmarks(at pages: Set<Page>) async throws {
        removedPages.append(contentsOf: pages)
        removeExpectation.fulfill()
        if let removeError {
            throw removeError
        }
        if suspendRemoval {
            await withCheckedContinuation { removalContinuation = $0 }
        }
    }

    func removeAllPageBookmarks() async throws {}

    func resumeRemoval() {
        removalContinuation?.resume()
        removalContinuation = nil
    }
}

private enum TestError: Error {
    case expected
}
#endif
