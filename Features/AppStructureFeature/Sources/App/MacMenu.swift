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

        builder.insertSibling(settingsMenu, afterMenu: .about)
        builder.insertChild(viewMenu, atStartOfMenu: .view)
        builder.insertSibling(goMenu, afterMenu: .view)
        builder.insertSibling(playbackMenu, afterMenu: goMenu.identifier)
    }

    // MARK: Private

    private static var settingsMenu: UIMenu {
        UIMenu(options: .displayInline, children: [
            UIKeyCommand(
                title: l("menu_settings", table: .android) + "…",
                action: #selector(AppViewController.showSettings(_:)),
                input: ",",
                modifierFlags: .command
            ),
        ])
    }

    private static var viewMenu: UIMenu {
        UIMenu(options: .displayInline, children: [
            UIKeyCommand(
                title: l("translation.text-type.translation"),
                action: #selector(QuranMenuCommands.toggleTranslation(_:)),
                input: "t",
                modifierFlags: .command
            ),
            UIKeyCommand(
                title: l("menu.mac.bigger-text"),
                action: #selector(QuranMenuCommands.increaseTranslationFontSize(_:)),
                input: "+",
                modifierFlags: .command
            ),
            // ⌘= is ⌘+ without Shift on most keyboards.
            alternate(#selector(QuranMenuCommands.increaseTranslationFontSize(_:)), input: "=", modifierFlags: .command),
            UIKeyCommand(
                title: l("menu.mac.smaller-text"),
                action: #selector(QuranMenuCommands.decreaseTranslationFontSize(_:)),
                input: "-",
                modifierFlags: .command
            ),
        ])
    }

    // The mushaf reads right to left, so the next page is to the left.
    private static let goMenu = UIMenu(
        title: l("menu.mac.go"),
        identifier: UIMenu.Identifier("com.quran.menu.go"),
        children: [
            UIKeyCommand(
                title: l("menu.mac.next-page"),
                action: #selector(QuranMenuCommands.showNextPage(_:)),
                input: UIKeyCommand.inputLeftArrow,
                modifierFlags: []
            ),
            UIKeyCommand(
                title: l("menu.mac.previous-page"),
                action: #selector(QuranMenuCommands.showPreviousPage(_:)),
                input: UIKeyCommand.inputRightArrow,
                modifierFlags: []
            ),
            alternate(#selector(QuranMenuCommands.showNextPage(_:)), input: UIKeyCommand.inputDownArrow),
            alternate(#selector(QuranMenuCommands.showNextPage(_:)), input: UIKeyCommand.inputPageDown),
            alternate(#selector(QuranMenuCommands.showPreviousPage(_:)), input: UIKeyCommand.inputUpArrow),
            alternate(#selector(QuranMenuCommands.showPreviousPage(_:)), input: UIKeyCommand.inputPageUp),
            UIMenu(options: .displayInline, children: [
                UIKeyCommand(
                    title: l("menu_search", table: .android),
                    action: #selector(AppViewController.showSearch(_:)),
                    input: "f",
                    modifierFlags: .command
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
                input: UIKeyCommand.inputLeftArrow,
                modifierFlags: .command
            ),
            UIKeyCommand(
                title: l("translation.verse.previous"),
                action: #selector(QuranMenuCommands.playPreviousVerse(_:)),
                input: UIKeyCommand.inputRightArrow,
                modifierFlags: .command
            ),
            UIKeyCommand(
                title: l("stop", table: .android),
                action: #selector(QuranMenuCommands.stopPlayback(_:)),
                input: ".",
                modifierFlags: .command
            ),
        ])
    }

    /// A hidden extra shortcut for a visible command. Commands sharing an action need distinct property lists.
    private static func alternate(_ action: Selector, input: String, modifierFlags: UIKeyModifierFlags = []) -> UIKeyCommand {
        let command = UIKeyCommand(title: "", action: action, input: input, modifierFlags: modifierFlags, propertyList: input)
        command.attributes = .hidden
        return command
    }
}
