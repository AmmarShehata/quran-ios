//
//  ReadingSelectorViewController.swift
//  Quran
//
//  Created by Mohamed Afifi on 2023-02-13.
//  Copyright © 2023 Quran.com. All rights reserved.
//

import Localization
import SwiftUI

final class ReadingSelectorViewController: UIHostingController<ReadingSelector> {
    init(viewModel: ReadingSelectorViewModel) {
        super.init(rootView: ReadingSelector(viewModel: viewModel))

        navigationItem.title = l("reading.selector.title")
        navigationItem.prompt = ReadingSelectorHint.navigationPrompt(isMac: ProcessInfo.processInfo.isMacCatalystApp)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Where the Reading Selector shows its hint. A Mac window has no navigation-bar prompt, so the hint sits in the page.
enum ReadingSelectorHint {
    static func navigationPrompt(isMac: Bool) -> String? {
        isMac ? nil : hint
    }

    static func inlineHint(isMac: Bool) -> String? {
        isMac ? hint : nil
    }

    // MARK: Private

    private static var hint: String { l("reading.selector.selection-description") }
}
