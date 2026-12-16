#if QURAN_SYNC
import Localization
import MobileSync
import MobileSyncTestSupport
import QuranAnnotations
import QuranKit
import QuranResources
import QuranTextKit
import UIKit
import XCTest
@testable import AnnotationsService
@testable import BookmarksFeature

@MainActor
final class AyahSetViewControllerTests: XCTestCase {
    private let database = MobileSyncTestDatabase.shared

    override func setUp() async throws {
        try await super.setUp()
        try await database.reset()
        BookmarksPreferences.reset()
    }

    override func tearDown() async throws {
        try await database.reset()
        BookmarksPreferences.reset()
        try await super.tearDown()
    }

    func test_editingPageWithAyahs_showsDeleteAllOnTheLeadingSide() throws {
        let viewModel = makeViewModel(collection: try collection(ayahs: [(1, 1)]))
        let viewController = AyahSetViewController(viewModel: viewModel)

        viewModel.editMode = .active

        let deleteAll = try XCTUnwrap(viewController.navigationItem.leftBarButtonItem)
        XCTAssertEqual(deleteAll.title, l("bookmarks.delete-all"))
        XCTAssertEqual(deleteAll.tintColor, .systemRed)
        XCTAssertTrue(viewController.navigationItem.hidesBackButton)
    }

    func test_editingEmptyPage_hasNoLeadingItem() throws {
        let viewModel = makeViewModel(collection: try collection(ayahs: []))
        let viewController = AyahSetViewController(viewModel: viewModel)

        viewModel.editMode = .active

        XCTAssertNil(viewController.navigationItem.leftBarButtonItem)
        XCTAssertFalse(viewController.navigationItem.hidesBackButton)
    }

    func test_notEditing_hasNoLeadingItem() throws {
        let viewModel = makeViewModel(collection: try collection(ayahs: [(1, 1)]))
        let viewController = AyahSetViewController(viewModel: viewModel)

        XCTAssertNil(viewController.navigationItem.leftBarButtonItem)
        XCTAssertFalse(viewController.navigationItem.hidesBackButton)
    }

    func test_removeAllAyahs_removesTheLeadingItem() async throws {
        let service = makeService()
        _ = try await service.createCollection(named: "Personal")
        let personalID = try await storedCollection { $0.name == "Personal" }.id
        try await service.addAyahs([try ayah(1, 1)], toCollectionWithID: personalID)
        let personal = try await storedCollection { $0.id == personalID && $0.bookmarks.count == 1 }
        let viewModel = makeViewModel(collection: personal, service: service)
        let viewController = AyahSetViewController(viewModel: viewModel)
        viewModel.editMode = .active
        XCTAssertNotNil(viewController.navigationItem.leftBarButtonItem)
        XCTAssertTrue(viewController.navigationItem.hidesBackButton)

        await viewModel.removeAllAyahs()

        XCTAssertNil(viewController.navigationItem.leftBarButtonItem)
        XCTAssertFalse(viewController.navigationItem.hidesBackButton)
        XCTAssertNil(viewModel.error)
    }

    func test_menu_startsWithTheSortChoicesAndMarksTheCurrentOne() throws {
        BookmarksPreferences.reset()
        defer { BookmarksPreferences.reset() }
        let viewController = AyahSetViewController(viewModel: makeViewModel(collection: try collection(ayahs: [])))

        let sortMenu = try XCTUnwrap(viewController.navigationItem.rightBarButtonItems?.last?.menu?.children.first as? UIMenu)
        let choices = sortMenu.children.compactMap { $0 as? UIAction }

        XCTAssertEqual(choices.map(\.title), [
            l("bookmarks.collections.ayahs.sort.newest-first"),
            l("bookmarks.collections.ayahs.sort.quran-order"),
        ])
        XCTAssertEqual(choices.map(\.state), [.on, .off])
    }

    func test_onMac_pageWithAyahs_putsDeleteAllInTheOverflowMenuAndHasNoEdit() throws {
        let viewModel = makeViewModel(collection: try collection(ayahs: [(1, 1)]))
        let viewController = AyahSetViewController(viewModel: viewModel, isMac: true)

        let items = viewController.navigationItem.rightBarButtonItems ?? []
        XCTAssertEqual(items.count, 1, "Only the overflow menu")
        let menu = try XCTUnwrap(items.first?.menu)
        XCTAssertEqual((menu.children.first as? UIMenu)?.children.map(\.title), [
            l("bookmarks.collections.ayahs.sort.newest-first"),
            l("bookmarks.collections.ayahs.sort.quran-order"),
        ])
        XCTAssertEqual(menu.children.last?.title, l("bookmarks.delete-all"))
        XCTAssertNil(viewController.navigationItem.leftBarButtonItem)
        XCTAssertFalse(viewController.navigationItem.hidesBackButton)
    }

    func test_onMac_emptyPage_hasNoDeleteAll() throws {
        let viewModel = makeViewModel(collection: try collection(ayahs: []))
        let viewController = AyahSetViewController(viewModel: viewModel, isMac: true)

        let titles = (viewController.navigationItem.rightBarButtonItems ?? []).flatMap { $0.menu?.children ?? [] }
            .map(\.title)
        XCTAssertFalse(titles.contains(l("bookmarks.delete-all")))
    }

    func test_onMac_removeAllAyahs_takesDeleteAllAway() async throws {
        let service = makeService()
        try await service.createCollection(named: "Personal")
        let personalID = try await storedCollection { $0.name == "Personal" }.id
        try await service.addAyahs([try ayah(1, 1)], toCollectionWithID: personalID)
        let personal = try await storedCollection { $0.id == personalID && $0.bookmarks.count == 1 }
        let viewModel = makeViewModel(collection: personal, service: service)
        let viewController = AyahSetViewController(viewModel: viewModel, isMac: true)
        let emptied = expectation(description: "Observes the emptied collection")
        let observation = viewModel.$content
            .filter(\.ayahs.isEmpty)
            .prefix(1)
            .sink { _ in emptied.fulfill() }
        let task = Task { await viewModel.start() }

        await viewModel.removeAllAyahs()
        await fulfillment(of: [emptied], timeout: 2)

        task.cancel()
        observation.cancel()
        let titles = (viewController.navigationItem.rightBarButtonItems ?? []).flatMap { $0.menu?.children ?? [] }
            .map(\.title)
        XCTAssertFalse(titles.contains(l("bookmarks.delete-all")))
        XCTAssertNil(viewModel.error)
    }

    private func makeViewModel(
        collection: AyahBookmarkCollection,
        service: AyahBookmarkCollectionService? = nil
    ) -> AyahSetViewModel {
        AyahSetViewModel(
            dataSource: BookmarkCollectionAyahSetDataSource(collection: collection, service: service ?? makeService()),
            quranTextDataService: QuranTextDataService(
                databasesURL: URL(fileURLWithPath: "/tmp/unavailable-translations-database"),
                quranFileURL: QuranResources.quranUthmaniV2Database
            ),
            navigateToAyah: { _ in },
            dataSourceDeleted: {}
        )
    }

    private func makeService() -> AyahBookmarkCollectionService {
        AyahBookmarkCollectionService(quranDataService: database.quranDataService)
    }

    private func collection(ayahs: [(sura: Int, ayah: Int)]) throws -> AyahBookmarkCollection {
        AyahBookmarkCollection(
            id: "personal",
            name: "Personal",
            isDefault: false,
            isReadOnly: false,
            bookmarks: try ayahs.map { verse in
                AyahCollectionBookmark(
                    id: "\(verse.sura):\(verse.ayah)",
                    collectionID: "personal",
                    ayah: try ayah(verse.sura, verse.ayah),
                    addedDate: Date(timeIntervalSince1970: 0)
                )
            }
        )
    }

    private func ayah(_ sura: Int, _ ayah: Int) throws -> AyahNumber {
        try XCTUnwrap(AyahNumber(quran: .hafsMadani1405, sura: sura, ayah: ayah))
    }

    private func storedCollection(
        where matches: (AyahBookmarkCollection) -> Bool
    ) async throws -> AyahBookmarkCollection {
        let iterator = database.quranDataService.collectionsWithBookmarksSequence().makeAsyncIterator()
        while let stored = try await iterator.next() {
            let collections = AyahBookmarkCollectionService.collections(from: stored, quran: .hafsMadani1405)
            if let collection = collections.first(where: matches) {
                return collection
            }
        }
        throw AyahSetViewControllerTestError.expectedDatabaseStateNotObserved
    }
}

private enum AyahSetViewControllerTestError: Error {
    case expectedDatabaseStateNotObserved
}
#endif
