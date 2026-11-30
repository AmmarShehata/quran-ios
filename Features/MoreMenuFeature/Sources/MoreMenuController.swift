//
//  MoreMenuController.swift
//
//
//  Created by Afifi, Mohamed on 9/6/21.
//

import NoorUI
import SwiftUI
import UIKit

class MoreMenuController: UIHostingController<MoreMenuView> {
    // MARK: Lifecycle

    init(viewModel: MoreMenuViewModel) {
        self.viewModel = viewModel
        super.init(rootView: .init(store: viewModel))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Internal

    // On Mac the popover is its own key window, so menu bar commands start in its responder chain.
    // That chain runs through the presenting container, not the reader pushed inside it, so the
    // reader's commands, such as turning pages with the arrow keys, would be disabled. Commands
    // nothing in the chain handles go on to the view the popover points at, inside the reader.
    override func target(forAction action: Selector, withSender sender: Any?) -> Any? {
        if let target = super.target(forAction: action, withSender: sender) {
            return target
        }
        guard ProcessInfo.processInfo.isMacCatalystApp, let sourceView = popoverPresentationController?.sourceView else {
            return nil
        }
        return sourceView.target(forAction: action, withSender: sender)
    }

    // Commands start here only if the popover window's first responder is inside the menu.
    override var canBecomeFirstResponder: Bool {
        ProcessInfo.processInfo.isMacCatalystApp
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = nil
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = nil
    }

    override func preferredContentSizeDidChange(forChildContentContainer container: UIContentContainer) {
        super.preferredContentSizeDidChange(forChildContentContainer: container)
        preferredContentSize = container.preferredContentSize
    }

    // MARK: Private

    private let viewModel: MoreMenuViewModel
}
