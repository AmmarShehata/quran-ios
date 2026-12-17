//
//  GoToViewModelTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import QuranKit
import QuranTextKit
import XCTest
@testable import SearchFeature

@MainActor
final class GoToViewModelTests: XCTestCase {
    // MARK: Internal

    func test_return_opensTheFirstPlace() {
        sut.text = "36"

        sut.openSelection()

        XCTAssertEqual(opened, [.page(page(36))])
    }

    func test_arrows_moveWithinThePlaces() {
        sut.text = "36"

        sut.selectPrevious()
        XCTAssertEqual(sut.selection, .page(page(36)))
        sut.selectNext()
        sut.selectNext()
        sut.openSelection()

        XCTAssertEqual(opened, [.sura(sura(36))])
    }

    func test_typingMore_selectsTheNewFirstPlace() {
        sut.text = "3"
        sut.selectNext()
        sut.text = "36"

        XCTAssertEqual(sut.selection, .page(page(36)))
    }

    func test_unknownText_opensNothing() {
        sut.text = "605"

        sut.openSelection()

        XCTAssertEqual(opened, [])
    }

    func test_shortText_listsAFewPlaces() {
        sut.text = "a"

        XCTAssertEqual(sut.locations.count, 5)
    }

    // MARK: Private

    private let quran = Quran.hafsMadani1405
    private var opened: [QuranLocation] = []
    private lazy var sut = GoToViewModel(
        quran: quran,
        open: { [weak self] in self?.opened.append($0) },
        cancel: {}
    )

    private func page(_ number: Int) -> Page {
        Page(quran: quran, pageNumber: number)!
    }

    private func sura(_ number: Int) -> Sura {
        Sura(quran: quran, suraNumber: number)!
    }
}
