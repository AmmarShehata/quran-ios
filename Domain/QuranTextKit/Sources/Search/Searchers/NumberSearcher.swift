//
//  NumberSearcher.swift
//
//
//  Created by Mohamed Afifi on 2021-11-16.
//

import Foundation
import QuranKit
import QuranLocalization
import QuranText
import VerseTextPersistence

struct NumberSearcher: Searcher {
    // MARK: Internal

    let quranVerseTextPersistence: any VerseTextPersistence

    func autocomplete(term: SearchTerm, quran: Quran) throws -> [SearchText] {
        if Int(term.compactQuery) != nil {
            return term.buildAutocompletions(searchResults: [term.compactQuery])
        }
        return []
    }

    func search(for term: SearchTerm, quran: Quran) async throws -> [SearchResults] {
        let items: [SearchResult] = try await search(for: term, quran: quran)
        return [SearchResults(source: .quran, items: items)]
    }

    // MARK: Private

    private func search(for term: SearchTerm, quran: Quran) async throws -> [SearchResult] {
        let components = term.numbers
        guard !components.isEmpty else {
            return []
        }
        if components.count == 2 {
            return [try await parseVerseResult(
                sura: components[0],
                verse: components[1],
                quran: quran
            )].compactMap { $0 }
        } else {
            return [
                parseSuraResult(sura: components[0], quran: quran),
                parseJuzResult(juz: components[0], quran: quran),
                parseHizbResult(hizb: components[0], quran: quran),
                parsePageResult(page: components[0], quran: quran),
            ].compactMap { $0 }
        }
    }

    private func parseVerseResult(sura: Int, verse: Int, quran: Quran) async throws -> SearchResult? {
        guard let verse = quran.verses.first(where: { $0.sura.suraNumber == sura && $0.ayah == verse }) else {
            return nil
        }
        let ayahText = try await quranVerseTextPersistence.textForVerse(verse)
        return SearchResult(text: ayahText, ranges: [], ayah: verse)
    }

    private func parseSuraResult(sura: Int, quran: Quran) -> SearchResult? {
        guard let sura = quran.suras.first(where: { $0.suraNumber == sura }) else {
            return nil
        }
        return SearchResult(text: sura.localizedName(withPrefix: true), ranges: [], ayah: sura.firstVerse)
    }

    private func parsePageResult(page: Int, quran: Quran) -> SearchResult? {
        guard let page = quran.pages.first(where: { $0.pageNumber == page }) else {
            return nil
        }
        return SearchResult(text: page.localizedName, ranges: [], ayah: page.firstVerse)
    }

    private func parseJuzResult(juz: Int, quran: Quran) -> SearchResult? {
        guard let juz = quran.juzs.first(where: { $0.juzNumber == juz }) else {
            return nil
        }
        return SearchResult(text: juz.localizedName, ranges: [], ayah: juz.firstVerse)
    }

    private func parseHizbResult(hizb: Int, quran: Quran) -> SearchResult? {
        guard let hizb = quran.hizbs.first(where: { $0.hizbNumber == hizb }) else {
            return nil
        }
        return SearchResult(text: hizb.localizedName, ranges: [], ayah: hizb.firstVerse)
    }
}
