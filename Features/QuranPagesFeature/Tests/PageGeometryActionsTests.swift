import NoorUI
import QuranKit
import QuranPagesFeature
import SwiftUI
import XCTest

@MainActor
final class PageGeometryActionsTests: XCTestCase {
    func test_pagesTurnedAwayNoLongerAnswerHitTests() {
        let pages = Array(Quran.hafsMadani1405.pages[9 ... 12])
        let model = PagesModel(selection: pages[0])
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: PagesTestView(model: model, pages: pages))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }

        for page in pages.dropFirst() {
            model.selection = page
            // Lay out at once, as UIKit does after a page turn. A page removed in this pass keeps its
            // last geometry actions in the collected preference.
            window.layoutIfNeeded()
            waitUntil { model.versesAtCenter.contains(page.firstVerse) }
        }

        XCTAssertEqual(model.versesAtCenter, [pages[3].firstVerse])
    }

    private func waitUntil(_ condition: () -> Bool) {
        let deadline = Date().addingTimeInterval(5)
        while !condition(), Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        XCTAssertTrue(condition(), "Timed out")
    }
}

@MainActor
private final class PagesModel: ObservableObject {
    init(selection: Page) {
        self.selection = selection
    }

    @Published var selection: Page
    @Published var actions: [PageGeometryActions] = []

    /// What each collected page answers at the window's center, as `ContentViewController` asks them.
    var versesAtCenter: [AyahNumber] {
        actions.compactMap { $0.verse(CGPoint(x: 195, y: 422)) }
    }
}

private struct PagesTestView: View {
    @ObservedObject var model: PagesModel
    let pages: [Page]

    var body: some View {
        PageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .horizontal,
            interPageSpacing: 0,
            animated: false,
            selection: $model.selection
        ) {
            ForEach(pages) { page in
                // Every page fills the window, so each one claims the center while it shows.
                Color.clear
                    .geometryActions(PageGeometryActions(id: page.pageNumber, word: { _ in nil }, verse: { _ in page.firstVerse }))
            }
        }
        .collectGeometryActions($model.actions)
    }
}
