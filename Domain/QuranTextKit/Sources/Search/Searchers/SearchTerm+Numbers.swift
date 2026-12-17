//
//  SearchTerm+Numbers.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Foundation

extension SearchTerm {
    // MARK: Internal

    /// The typed number, or the sura and ayah of "2:255". Empty when the term is anything else.
    var numbers: [Int] {
        let components = compactQuery.components(separatedBy: ":")
        guard components.count <= 2 else {
            return []
        }
        let result = components.compactMap { parseInt($0) }
        return result.count == components.count ? result : []
    }

    // MARK: Private

    private static let numberParser: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en")
        return formatter
    }()

    private func parseInt(_ value: String) -> Int? {
        guard let number = Self.numberParser.number(from: value) else {
            return nil
        }
        switch CFNumberGetType(number) {
        case .charType, .intType, .nsIntegerType, .shortType, .sInt8Type, .sInt16Type, .sInt32Type, .sInt64Type:
            return number.intValue
        default: return nil
        }
    }
}
