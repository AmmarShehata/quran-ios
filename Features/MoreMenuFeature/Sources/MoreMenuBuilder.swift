//
//  MoreMenuBuilder.swift
//  Quran
//
//  Created by Afifi, Mohamed on 4/1/19.
//  Copyright © 2019 Quran.com. All rights reserved.
//

import UIKit

@MainActor
public struct MoreMenuBuilder {
    // MARK: Lifecycle

    public init() {
    }

    // MARK: Public

    public func build(withListener listener: MoreMenuListener, model: MoreMenuModel) -> UIViewController {
        let viewModel = MoreMenuViewModel(model: model)
        let viewController = MoreMenuController(viewModel: viewModel)
        viewModel.listener = listener
        return viewController
    }

    /// The Themes & Settings sheet the More menu opens, for callers that open it directly.
    public func buildThemeSettings(showFontSize: Bool, showArabicFontSize: Bool) -> UIViewController {
        themeSettingsController(showFontSize: showFontSize, showArabicFontSize: showArabicFontSize)
    }
}
