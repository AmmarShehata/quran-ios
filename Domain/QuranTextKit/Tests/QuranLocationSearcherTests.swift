//
//  QuranLocationSearcherTests.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import QuranKit
import XCTest
@testable import QuranTextKit

final class QuranLocationSearcherTests: XCTestCase {
    // MARK: Internal

    func test_numberInBothRanges_offersThePageThenTheSura() {
        XCTAssertEqual(locations("36"), [.page(page(36)), .sura(sura(36))])
    }

    func test_numberAboveLastSura_isAPage() {
        XCTAssertEqual(locations("115"), [.page(page(115))])
        XCTAssertEqual(locations(" 604 "), [.page(page(604))])
    }

    func test_numberOutsideTheQuran_findsNothing() {
        XCTAssertEqual(locations("0"), [])
        XCTAssertEqual(locations("605"), [])
    }

    func test_arabicDigits_areNumbers() {
        XCTAssertEqual(locations("٦٠٤"), [.page(page(604))])
    }

    func test_suraAndAyah_isAVerse() {
        XCTAssertEqual(locations("2:255"), [.ayah(AyahNumber(quran: quran, sura: 2, ayah: 255)!)])
        XCTAssertEqual(locations("2:287"), [])
    }

    func test_suraName_ignoresMarksHyphensAndCase() {
        XCTAssertEqual(locations("yasin").first, .sura(sura(36)))
        XCTAssertEqual(locations("al-baqarah").first, .sura(sura(2)))
        XCTAssertEqual(locations("al baqarah").first, .sura(sura(2)))
    }

    func test_arabicSuraName_isFound() {
        XCTAssertEqual(locations("البقرة").first, .sura(sura(2)))
    }

    func test_closestSuraName_comesFirst() {
        XCTAssertEqual(locations("sad").first, .sura(sura(38)))
        XCTAssertEqual(locations("nas").first, .sura(sura(114)))
    }

    func test_emptyPunctuationOrUnknownText_findsNothing() {
        XCTAssertEqual(locations(""), [])
        XCTAssertEqual(locations("-"), [])
        XCTAssertEqual(locations("zzz"), [])
    }

    // MARK: Private

    private let quran = Quran.hafsMadani1405

    private func locations(_ text: String) -> [QuranLocation] {
        QuranLocationSearcher().locations(for: text, in: quran)
    }

    private func page(_ number: Int) -> Page {
        Page(quran: quran, pageNumber: number)!
    }

    private func sura(_ number: Int) -> Sura {
        Sura(quran: quran, suraNumber: number)!
    }
}
