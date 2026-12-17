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

    // On Mac nothing in the reader takes keyboard focus, so the reader takes first responder
    // itself; otherwise menu bar commands never reach it. The controller, not QuranView, takes
    // it because QuranView ignores taps while it is first responder.
    override var canBecomeFirstResponder: Bool {
        ProcessInfo.processInfo.isMacCatalystApp
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action {
        case #selector(showNextPage(_:)), #selector(showPreviousPage(_:)):
            return !isTypingOrPresenting && !(isVerticalArrow(sender) && interactor.quranMode == .translation)
        case #selector(togglePlayback(_:)), #selector(playNextVerse(_:)), #selector(playPreviousVerse(_:)):
            return !isTypingOrPresenting && interactor.canTogglePlayPause
        case #selector(stopPlayback(_:)):
            // Stop also cancels the download before playback, as the toolbar's button does.
            return !isTypingOrPresenting && interactor.canStopAudio
        case #selector(toggleTranslation(_:)), #selector(showThemeSettings(_:)):
            return !isTypingOrPresenting
        case #selector(toggleTwoPages(_:)):
            return !isTypingOrPresenting && interactor.canToggleTwoPages
        case #selector(toggleWordPointer(_:)):
            return !isTypingOrPresenting && interactor.canToggleWordPointer
        case #selector(copy(_:)):
            return !isTypingOrPresenting && openAyahMenu?.canPerformAction(action, withSender: sender) == true
        default:
            return super.canPerformAction(action, withSender: sender)
        }
    }

    override func validate(_ command: UICommand) {
        super.validate(command)
        switch command.action {
        case #selector(toggleTranslation(_:)):
            command.state = interactor.quranMode == .translation ? .on : .off
        case #selector(toggleTwoPages(_:)):
            command.state = interactor.isTwoPagesEnabled ? .on : .off
        case #selector(toggleWordPointer(_:)):
            command.state = interactor.isWordPointerActive ? .on : .off
        default:
            break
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

    func toggleTwoPages(_ sender: Any?) {
        interactor.toggleTwoPages()
    }

    func toggleWordPointer(_ sender: Any?) {
        interactor.toggleWordPointer()
    }

    func showThemeSettings(_ sender: Any?) {
        interactor.showThemeSettings()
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

    /// Verses are selected only while their menu is open, and the reader can be what has the keyboard then.
    override func copy(_ sender: Any?) {
        openAyahMenu?.copy(sender)
    }

    // MARK: Private

    /// Text fields and full screens over the reader keep their keys, so arrows and space still edit text.
    /// A popover such as the More menu leaves the pages usable unless something in it takes typing.
    private var isTypingOrPresenting: Bool {
        if view.findFirstResponder() is UITextInput {
            return true
        }
        guard let presented = presentedViewController else {
            return false
        }
        return presented.modalPresentationStyle != .popover || presented.view.findFirstResponder() is UITextInput
    }

    /// Up and down scroll a translation page, so they turn pages only in the Quran mushaf.
    private func isVerticalArrow(_ sender: Any?) -> Bool {
        let input = (sender as? UIKeyCommand)?.input
        return input == UIKeyCommand.inputUpArrow || input == UIKeyCommand.inputDownArrow
    }
}
