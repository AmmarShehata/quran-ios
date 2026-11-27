//
//  QuranViewController+MenuCommands.swift
//
//
//  Created by Ammar Shehata on 2026-11-27.
//

import UIKit
import UIx

extension QuranViewController: QuranMenuCommands {
    // MARK: Internal

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action {
        case #selector(showNextPage(_:)), #selector(showPreviousPage(_:)):
            return !isTypingOrPresenting && !(isVerticalArrow(sender) && interactor.quranMode == .translation)
        case #selector(togglePlayback(_:)), #selector(stopPlayback(_:)),
             #selector(playNextVerse(_:)), #selector(playPreviousVerse(_:)):
            return !isTypingOrPresenting && interactor.canTogglePlayPause
        case #selector(increaseTranslationFontSize(_:)), #selector(decreaseTranslationFontSize(_:)):
            return !isTypingOrPresenting && interactor.quranMode == .translation
        case #selector(toggleTranslation(_:)):
            return !isTypingOrPresenting
        default:
            return super.canPerformAction(action, withSender: sender)
        }
    }

    override func validate(_ command: UICommand) {
        super.validate(command)
        if command.action == #selector(toggleTranslation(_:)) {
            command.state = interactor.quranMode == .translation ? .on : .off
        }
    }

    func showNextPage(_ sender: Any?) {
        interactor.showNextPage()
    }

    func showPreviousPage(_ sender: Any?) {
        interactor.showPreviousPage()
    }

    func toggleTranslation(_ sender: Any?) {
        interactor.toggleQuranMode()
    }

    func increaseTranslationFontSize(_ sender: Any?) {
        interactor.changeTranslationFontSize(bigger: true)
    }

    func decreaseTranslationFontSize(_ sender: Any?) {
        interactor.changeTranslationFontSize(bigger: false)
    }

    func togglePlayback(_ sender: Any?) {
        interactor.togglePlayPauseFromKeyboard()
    }

    func stopPlayback(_ sender: Any?) {
        interactor.stopFromKeyboard()
    }

    func playNextVerse(_ sender: Any?) {
        interactor.stepForwardFromKeyboard()
    }

    func playPreviousVerse(_ sender: Any?) {
        interactor.stepBackwardFromKeyboard()
    }

    // MARK: Private

    /// Text fields and presented screens keep their keys, so arrows and space still edit text.
    private var isTypingOrPresenting: Bool {
        presentedViewController != nil || view.findFirstResponder() is UITextInput
    }

    /// Up and down scroll a translation page, so they turn pages only in the Quran mushaf.
    private func isVerticalArrow(_ sender: Any?) -> Bool {
        let input = (sender as? UIKeyCommand)?.input
        return input == UIKeyCommand.inputUpArrow || input == UIKeyCommand.inputDownArrow
    }
}
