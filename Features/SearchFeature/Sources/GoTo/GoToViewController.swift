//
//  GoToViewController.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI
import UIKit
import UIx

final class GoToViewController: UIHostingController<GoToView> {
    // MARK: Lifecycle

    init(viewModel: GoToViewModel) {
        self.viewModel = viewModel
        super.init(rootView: GoToView(viewModel: viewModel))
        modalPresentationStyle = .formSheet
        if #available(iOS 16.0, *) {
            sizingOptions = .preferredContentSize
        }
    }

    @available(*, unavailable)
    @MainActor
    dynamic required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Internal

    /// The text field has the keyboard, so the arrows that move between the places, and Esc, need priority over it.
    override var keyCommands: [UIKeyCommand]? {
        [
            command(UIKeyCommand.inputDownArrow, #selector(selectNext)),
            command(UIKeyCommand.inputUpArrow, #selector(selectPrevious)),
            command(UIKeyCommand.inputEscape, #selector(close)),
        ]
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action {
        case #selector(selectNext), #selector(selectPrevious), #selector(close):
            // An input method needs these keys while it composes text.
            let field = view.findFirstResponder() as? UITextInput
            return field?.markedTextRange == nil
        default:
            return super.canPerformAction(action, withSender: sender)
        }
    }

    // MARK: Private

    private let viewModel: GoToViewModel

    private func command(_ input: String, _ action: Selector) -> UIKeyCommand {
        let command = UIKeyCommand(input: input, modifierFlags: [], action: action)
        command.wantsPriorityOverSystemBehavior = true
        return command
    }

    @objc
    private func selectNext() {
        viewModel.selectNext()
    }

    @objc
    private func selectPrevious() {
        viewModel.selectPrevious()
    }

    @objc
    private func close() {
        viewModel.cancel()
    }
}
