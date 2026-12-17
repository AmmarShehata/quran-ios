//
//  MacMenu.swift
//
//
//  Created by Ammar Shehata on 2026-11-27.
//

import Localization
import QuranViewFeature
import UIKit

/// The Mac menu bar. Commands reach the tabs and the reader through the responder chain,
/// so each one is enabled only while a screen that handles it is active.
@MainActor
public enum MacMenu {
    // MARK: Public

    public static func build(with builder: UIMenuBuilder) {
        guard builder.system == .main else {
            return
        }
        // Document and formatting items don't apply, and ⌘F opens Search instead of Find.
        if #available(iOS 16.0, macCatalyst 16.0, *) {
            builder.remove(menu: .document)
        }
        builder.remove(menu: .format)
        builder.remove(menu: .find)
        // One main window; Settings opens its own with ⌘,.
        builder.remove(menu: .newScene)
        // There is no help book, so its only item says that help isn't available.
        builder.remove(menu: .help)

        builder.insertSibling(settingsMenu, afterMenu: .about)
        builder.insertChild(viewMenu, atStartOfMenu: .view)
        builder.insertSibling(goMenu, afterMenu: .view)
        builder.insertSibling(playbackMenu, afterMenu: goMenu.identifier)
    }

    // MARK: Private

    private static var settingsMenu: UIMenu {
        UIMenu(options: .displayInline, children: [
            UIKeyCommand(
                title: l("tab.settings") + "…",
                action: #selector(AppViewController.showSettings(_:)),
                input: ",",
                modifierFlags: .command
            ),
        ])
    }

    private static var viewMenu: UIMenu {
        UIMenu(options: .displayInline, children: [
            UIMenu(options: .displayInline, children: MacSection.allCases.enumerated().map { index, section in
                UIKeyCommand(
                    title: section.title,
                    action: #selector(AppViewController.showSection(_:)),
                    input: "\(index + 1)",
                    modifierFlags: .command,
                    propertyList: section.rawValue
                )
            }),
            UIKeyCommand(
                title: l("translation.text-type.translation"),
                action: #selector(QuranMenuCommands.toggleTranslation(_:)),
                input: "t",
                modifierFlags: .command
            ),
            UIMenu(options: .displayInline, children: [
                UICommand(title: l("menu.twoPages"), action: #selector(QuranMenuCommands.toggleTwoPages(_:))),
                UICommand(title: l("menu.pointer"), action: #selector(QuranMenuCommands.toggleWordPointer(_:))),
            ]),
            UIMenu(options: .displayInline, children: [
                UICommand(
                    title: l("menu.theme_settings") + "…",
                    action: #selector(QuranMenuCommands.showThemeSettings(_:))
                ),
            ]),
        ])
    }

    // The mushaf reads right to left, so the next page is to the left.
    private static let goMenu = UIMenu(
        title: l("menu.mac.go"),
        identifier: UIMenu.Identifier("com.quran.menu.go"),
        children: [
            pageTurn(#selector(QuranMenuCommands.showNextPage(_:)), title: l("menu.mac.next-page"), input: UIKeyCommand.inputLeftArrow),
            pageTurn(
                #selector(QuranMenuCommands.showPreviousPage(_:)),
                title: l("menu.mac.previous-page"),
                input: UIKeyCommand.inputRightArrow
            ),
            hiddenPageTurn(#selector(QuranMenuCommands.showNextPage(_:)), input: UIKeyCommand.inputDownArrow),
            hiddenPageTurn(#selector(QuranMenuCommands.showNextPage(_:)), input: UIKeyCommand.inputPageDown),
            hiddenPageTurn(#selector(QuranMenuCommands.showPreviousPage(_:)), input: UIKeyCommand.inputUpArrow),
            hiddenPageTurn(#selector(QuranMenuCommands.showPreviousPage(_:)), input: UIKeyCommand.inputPageUp),
            UIMenu(options: .displayInline, children: [
                UIKeyCommand(
                    title: l("tab.search"),
                    action: #selector(AppViewController.showSearch(_:)),
                    input: "f",
                    modifierFlags: .command
                ),
                // Finder's shortcut for Go to Folder. Google Drive takes Preview's ⌥⌘G in every app.
                UIKeyCommand(
                    title: l("menu.mac.go-to") + "…",
                    action: #selector(AppViewController.showGoTo(_:)),
                    input: "g",
                    modifierFlags: [.command, .shift]
                ),
            ]),
        ]
    )

    private static var playbackMenu: UIMenu {
        UIMenu(title: l("menu.mac.playback"), children: [
            UIKeyCommand(
                title: l("menu.mac.play-pause"),
                action: #selector(QuranMenuCommands.togglePlayback(_:)),
                input: " ",
                modifierFlags: []
            ),
            UIKeyCommand(
                title: l("translation.verse.next"),
                action: #selector(QuranMenuCommands.playNextVerse(_:)),
                input: UIKeyCommand.inputRightArrow,
                modifierFlags: .command
            ),
            UIKeyCommand(
                title: l("translation.verse.previous"),
                action: #selector(QuranMenuCommands.playPreviousVerse(_:)),
                input: UIKeyCommand.inputLeftArrow,
                modifierFlags: .command
            ),
            UIKeyCommand(
                title: l("audio.stop"),
                action: #selector(QuranMenuCommands.stopPlayback(_:)),
                input: ".",
                modifierFlags: .command
            ),
        ])
    }

    /// A page-turning key. Commands sharing an action need distinct property lists.
    /// It wins over keyboard focus, so the arrows still turn pages while a popover over the reader,
    /// such as the More menu, is key; the reader turns it off while text takes the keys.
    private static func pageTurn(_ action: Selector, title: String, input: String) -> UIKeyCommand {
        let command = UIKeyCommand(title: title, action: action, input: input, modifierFlags: [], propertyList: input)
        command.wantsPriorityOverSystemBehavior = true
        return command
    }

    /// A hidden extra page-turning key for a visible command.
    private static func hiddenPageTurn(_ action: Selector, input: String) -> UIKeyCommand {
        let command = pageTurn(action, title: "", input: input)
        command.attributes = .hidden
        return command
    }
}
