//
//  SettingsWindowBuilder.swift
//
//
//  Created by Ammar Shehata on 2026-12-01.
//

import AppDependencies
import AppIconFeature
import AudioDownloadsFeature
import Localization
import NoorUI
import ReadingSelectorFeature
import TranslationsFeature
import UIKit

@MainActor
public struct SettingsWindowBuilder {
    // MARK: Lifecycle

    public init(container: AppDependencies) {
        self.container = container
    }

    // MARK: Public

    public func build(selecting pane: SettingsPane) -> SettingsWindowViewController {
        let panes = SettingsPane.macPanes(isAppIconAvailable: container.appIconService().isAvailable)
        let viewController = SettingsWindowViewController(
            panes: panes,
            viewControllers: panes.map { navigationController(for: $0) }
        )
        viewController.select(pane)
        return viewController
    }

    // MARK: Private

    private let container: AppDependencies

    private func navigationController(for pane: SettingsPane) -> UINavigationController {
        let navigationController = UINavigationController()
        let root = rootViewController(for: pane, navigationController: navigationController)
        root.title = pane.title
        root.navigationItem.largeTitleDisplayMode = .never
        if #available(iOS 16.0, *) {
            root.navigationItem.style = .editor
        }
        navigationController.setViewControllers([root], animated: false)
        navigationController.tabBarItem = UITabBarItem(title: pane.title, image: pane.image.uiImage, selectedImage: nil)
        return navigationController
    }

    private func rootViewController(for pane: SettingsPane, navigationController: UINavigationController) -> UIViewController {
        switch pane {
        case .general:
            SettingsBuilder(container: container).build(navigationController: navigationController, showsPaneLinks: false)
        case .appIcon:
            AppIconBuilder(container: container).build(source: .settings)
        case .mushaf:
            ReadingSelectorBuilder(container: container).build()
        case .audio:
            AudioPlaybackBuilder().build(navigationController: navigationController)
        case .downloads:
            AudioDownloadsBuilder(container: container).build()
        case .translations:
            TranslationsListBuilder(container: container).build()
        case .diagnostics:
            DiagnosticsBuilder(container: container).build(navigationController: navigationController)
        }
    }
}

private extension SettingsPane {
    var title: String {
        switch self {
        case .general: l("settings.mac.general")
        case .appIcon: l("app_icon.title")
        case .mushaf: l("reading.selector.title")
        case .audio: l("audio.playback.title")
        case .downloads: lAndroid("audio_manager")
        case .translations: lAndroid("prefs_translations")
        case .diagnostics: l("diagnostics.title")
        }
    }

    var image: NoorSystemImage {
        switch self {
        case .general: .settings
        case .appIcon: .appIcon
        case .mushaf: .mushafs
        case .audio: .audio
        case .downloads: .downloads
        case .translations: .translation
        case .diagnostics: .debug
        }
    }
}
