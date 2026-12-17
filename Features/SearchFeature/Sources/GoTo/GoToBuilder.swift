//
//  GoToBuilder.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import QuranTextKit
import ReadingService
import UIKit

/// Builds the Mac's "Go to Page or Sura" sheet.
@MainActor
public struct GoToBuilder {
    // MARK: Lifecycle

    public init() {}

    // MARK: Public

    public func build(open: @escaping (QuranLocation) -> Void, cancel: @escaping () -> Void) -> UIViewController {
        GoToViewController(viewModel: GoToViewModel(
            quran: ReadingPreferences.shared.reading.quran,
            open: open,
            cancel: cancel
        ))
    }
}
