//
//  GoToViewModel.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Combine
import QuranKit
import QuranTextKit

@MainActor
final class GoToViewModel: ObservableObject {
    // MARK: Lifecycle

    init(quran: Quran, open: @escaping (QuranLocation) -> Void, cancel: @escaping () -> Void) {
        self.quran = quran
        onOpen = open
        self.cancel = cancel
    }

    // MARK: Internal

    let cancel: () -> Void

    @Published private(set) var locations: [QuranLocation] = []
    @Published private(set) var selection: QuranLocation?

    @Published var text = "" {
        didSet {
            guard text != oldValue else { return }
            locations = Array(searcher.locations(for: text, in: quran).prefix(Self.maxLocations))
            selection = locations.first
        }
    }

    func selectNext() {
        moveSelection(by: 1)
    }

    func selectPrevious() {
        moveSelection(by: -1)
    }

    func openSelection() {
        if let selection {
            onOpen(selection)
        }
    }

    func open(location: QuranLocation) {
        onOpen(location)
    }

    // MARK: Private

    /// Enough to choose from without turning the sheet into a second Search screen.
    private static let maxLocations = 5

    private let quran: Quran
    private let onOpen: (QuranLocation) -> Void
    private let searcher = QuranLocationSearcher()

    private func moveSelection(by offset: Int) {
        guard let selection, let index = locations.firstIndex(of: selection) else {
            return
        }
        self.selection = locations[min(max(index + offset, 0), locations.count - 1)]
    }
}
