//
//  QuranLocationSearcher.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import QuranKit
import QuranLocalization

/// A place in the Quran to open.
public enum QuranLocation: Hashable, Sendable {
    case page(Page)
    case sura(Sura)
    case ayah(AyahNumber)
}

/// Finds the pages, suras and verses a typed number or sura name can mean, best match first.
/// It reads no database, so it can run on every keystroke.
public struct QuranLocationSearcher {
    // MARK: Lifecycle

    public init() {}

    // MARK: Public

    public func locations(for text: String, in quran: Quran) -> [QuranLocation] {
        // Text with nothing but punctuation would match every name.
        guard let term = SearchTerm(text), !term.persistenceQuery.isEmpty else {
            return []
        }
        switch term.numbers.count {
        case 1:
            let number = term.numbers[0]
            let page = Page(quran: quran, pageNumber: number).map(QuranLocation.page)
            let sura = Sura(quran: quran, suraNumber: number).map(QuranLocation.sura)
            return [page, sura].compactMap { $0 }
        case 2:
            return [AyahNumber(quran: quran, sura: term.numbers[0], ayah: term.numbers[1])]
                .compactMap { $0.map(QuranLocation.ayah) }
        default:
            let suras = findSuras(matching: term, in: quran)
            if !suras.isEmpty {
                return suras.map(QuranLocation.sura)
            }
            // Names join the article with a hyphen, which the search ignores: "al baqarah" means "Al-Baqarah".
            guard let joined = SearchTerm(text.replacingOccurrences(of: " ", with: "")) else {
                return []
            }
            return findSuras(matching: joined, in: quran).map(QuranLocation.sura)
        }
    }

    // MARK: Private

    /// The shortest name is the closest to what was typed, so "sad" finds Sad before Al-Masad.
    private func findSuras(matching term: SearchTerm, in quran: Quran) -> [Sura] {
        let results = (try? SuraSearcher().search(for: term, quran: quran)) ?? []
        return results.flatMap(\.items).map(\.ayah.sura).orderedUnique()
            .map { (sura: $0, length: $0.localizedName().count) }
            .sorted { ($0.length, $0.sura.suraNumber) < ($1.length, $1.sura.suraNumber) }
            .map(\.sura)
    }
}
