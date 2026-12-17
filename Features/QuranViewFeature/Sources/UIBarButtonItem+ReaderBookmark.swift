//
//  UIBarButtonItem+ReaderBookmark.swift
//
//
//  Created by Mohamed Afifi on 2026-11-24.
//

import Localization
import NoorUI
#if QURAN_SYNC
import QuranAnnotations
#endif
import QuranKit
import QuranLocalization
import UIKit

/// The reader's bookmark button, in its own bar and in the rail.
extension UIBarButtonItem {
    #if QURAN_SYNC
    /// The reading bookmark button, disabled until `configureReadingBookmark` gives it the likely reading.
    static func readingBookmark(tap: @escaping @MainActor () -> Void) -> UIBarButtonItem {
        let view = ReaderReadingBookmarkButtonView(tap: tap)
        view.setRibbon(NoorSystemImage.bookmarkOutline.uiImage, color: .label)
        view.isEnabled = false
        view.accessibilityLabel = l("ayah.menu.reading-bookmark.title")
        let item = UIBarButtonItem(customView: view)
        item.isEnabled = false
        return item
    }

    /// Shows the likely reading's ribbon, filled when it's on the pages on screen. A long press opens the list of
    /// every reading bookmark, which VoiceOver gets as a custom action and the bar's overflow menu beside the tap.
    func configureReadingBookmark(
        _ button: ReaderReadingBookmarkButton,
        tap: @escaping @MainActor () -> Void,
        showAll: @escaping @MainActor () -> Void
    ) {
        guard let view = customView as? ReaderReadingBookmarkButtonView else {
            return
        }
        let image = (button.isHere ? NoorSystemImage.bookmark : .bookmarkOutline).uiImage
        // The outline is a thin line on the bar, so it takes the higher-contrast color in light mode.
        view.setRibbon(image, color: button.isHere ? button.slot.color : button.slot.outlineColor)
        view.isEnabled = button.isEnabled
        isEnabled = button.isEnabled
        view.longPress = showAll
        view.accessibilityLabel = button.title
        view.accessibilityValue = button.accessibilityValue
        let showAllTitle = l("bookmarks.reading.title")
        view.accessibilityCustomActions = button.isEnabled
            ? [UIAccessibilityCustomAction(name: showAllTitle) { _ in
                showAll()
                return true
            }]
            : nil
        if #available(iOS 16.0, *) {
            let attributes: UIMenuElement.Attributes = button.isEnabled ? [] : .disabled
            let tapAction = UIAction(
                title: button.title,
                image: image?.withTintColor(button.slot.color, renderingMode: .alwaysOriginal),
                attributes: attributes
            ) { _ in tap() }
            let showAllAction = UIAction(
                title: showAllTitle,
                image: ReadingBookmarkIcon.stack,
                attributes: attributes
            ) { _ in showAll() }
            menuRepresentation = UIMenu(title: button.title, image: image, children: [tapAction, showAllAction])
        }
    }
    #else
    /// The page bookmark button: a tap acts on the one page on screen, and for a spread of two it opens a menu that
    /// `configurePageBookmark` fills with both.
    static func pageBookmark(showsMenu: Bool, tap: @escaping @MainActor @Sendable () -> Void) -> UIBarButtonItem {
        if showsMenu {
            UIBarButtonItem(image: NoorSystemImage.bookmarkOutline.uiImage, menu: UIMenu())
        } else {
            NavigationBarButton.secondary(image: .bookmarkOutline, accessibilityLabel: l("bookmarks.page.add"), action: tap)
        }
    }

    /// Fills the ribbon when any of `pages`, the pages on screen in order, is bookmarked.
    func configurePageBookmark(
        _ pages: [ReaderPageBookmark],
        defaultTintColor: UIColor?,
        isMac: Bool = ProcessInfo.processInfo.isMacCatalystApp,
        toggle: @escaping @MainActor (Page) -> Void
    ) {
        let isBookmarked = pages.contains(where: \.isBookmarked)
        image = (isBookmarked ? NoorSystemImage.bookmark : .bookmarkOutline).uiImage
        if isMac, isBookmarked {
            // The Mac toolbar fills a tinted button with its tint, so the ribbon itself is red there.
            image = image?.withTintColor(.systemRed, renderingMode: .alwaysOriginal)
            tintColor = nil
        } else {
            tintColor = isBookmarked ? .systemRed : defaultTintColor
        }
        guard menu != nil else {
            accessibilityLabel = l(isBookmarked ? "bookmarks.page.remove" : "bookmarks.page.add")
            return
        }
        accessibilityLabel = l("bookmarks.page.add")
        accessibilityValue = pages.filter(\.isBookmarked).map(\.page.localizedName).joined(separator: l("list.separator"))
        // The Quran reads right to left, so a spread's first page is on the right in every language.
        let actions = zip(pages, ["bookmarks.page.right", "bookmarks.page.left"]).map { page, title in
            let action = UIAction(title: l(title), state: page.isBookmarked ? .on : .off) { _ in toggle(page.page) }
            if #available(iOS 16.0, *) {
                action.subtitle = page.page.localizedName
            }
            return action
        }
        menu = UIMenu(title: l("bookmarks.page.add"), children: actions)
    }
    #endif
}

#if !QURAN_SYNC
/// A page on screen and whether it's bookmarked.
struct ReaderPageBookmark: Equatable {
    let page: Page
    let isBookmarked: Bool
}
#endif
