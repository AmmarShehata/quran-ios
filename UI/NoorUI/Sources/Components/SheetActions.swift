//
//  SheetActions.swift
//  QuranEngine
//
//  Created by Ammar Shehata on 2026-12-01.
//

import Localization
import SwiftUI
import UIKit

/// How a UIKit sheet closes on iPad and iPhone: a leading × or a trailing Done.
/// On Mac both show Done in the sheet's footer.
public enum SheetDismissStyle {
    case close
    case done
}

/// The key that runs a Mac sheet footer's confirm button. Sheets that edit multi-line text use
/// ⌘Return, so Return still types a newline.
public enum SheetConfirmKey {
    case `return`
    case commandReturn
}

// MARK: - SwiftUI

extension View {
    /// On Mac, adds the sheet footer at the bottom right: Cancel (if given) and the confirm button,
    /// the Mac default button. Esc runs Cancel, or the confirm action when there is no Cancel.
    /// Elsewhere it returns the view unchanged.
    @ViewBuilder
    public func macSheetFooter(
        cancel: (@MainActor @Sendable () -> Void)? = nil,
        confirmTitle: String = l("button.done"),
        confirmKey: SheetConfirmKey = .return,
        confirm: @escaping @MainActor @Sendable () -> Void
    ) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            safeAreaInset(edge: .bottom) {
                MacSheetFooter(
                    cancel: cancel,
                    confirmTitle: confirmTitle,
                    confirmKey: confirmKey,
                    bindsKeys: true,
                    confirm: confirm
                )
            }
        } else {
            self
        }
    }

    /// A sheet's only way out: the leading × on iPad and iPhone, the footer's Done on Mac.
    @ViewBuilder
    public func sheetCloseAction(_ action: @escaping @MainActor @Sendable () -> Void) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            macSheetFooter(confirm: action)
        } else {
            toolbar {
                CloseToolbarItem(action: action)
            }
        }
    }

    /// A sheet with a primary action: × and the primary symbol in the bar on iPad and iPhone,
    /// Cancel and the titled primary button in the footer on Mac.
    @ViewBuilder
    public func sheetActions(
        cancel: @escaping @MainActor @Sendable () -> Void,
        primaryImage: NoorSystemImage,
        primaryTitle: String,
        primary: @escaping @MainActor @Sendable () -> Void
    ) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            macSheetFooter(cancel: cancel, confirmTitle: primaryTitle, confirm: primary)
        } else {
            toolbar {
                CloseToolbarItem(action: cancel)
                PrimaryActionToolbarItem(image: primaryImage, accessibilityLabel: primaryTitle, action: primary)
            }
        }
    }
}

// MARK: - UIKit

extension UIViewController {
    /// Sets how this sheet's content closes. Call it from `viewDidLoad` or just before presenting,
    /// never from an initializer: on Mac it loads the view to add the footer.
    /// - Parameter cancelButton: Backs out of an editing sheet: the leading bar item on iPad and iPhone. On Mac
    ///   the footer shows Cancel instead, which Esc runs too.
    public func setSheetDismissAction(
        _ style: SheetDismissStyle,
        confirmKey: SheetConfirmKey = .return,
        cancelButton: UIBarButtonItem? = nil,
        cancel: (@MainActor @Sendable () -> Void)? = nil,
        action: @escaping @MainActor @Sendable () -> Void
    ) {
        setSheetDismissAction(
            style,
            confirmKey: confirmKey,
            isMac: ProcessInfo.processInfo.isMacCatalystApp,
            cancelButton: cancelButton,
            cancel: cancel,
            action: action
        )
    }

    func setSheetDismissAction(
        _ style: SheetDismissStyle,
        confirmKey: SheetConfirmKey = .return,
        isMac: Bool,
        cancelButton: UIBarButtonItem? = nil,
        cancel: (@MainActor @Sendable () -> Void)? = nil,
        action: @escaping @MainActor @Sendable () -> Void
    ) {
        guard isMac else {
            if let cancelButton {
                navigationItem.leftBarButtonItem = cancelButton
            }
            switch style {
            case .close: navigationItem.leftBarButtonItem = NavigationBarButton.close(action: action)
            case .done: navigationItem.rightBarButtonItem = NavigationBarButton.done(action: action)
            }
            return
        }
        removeMacSheetFooter()
        addMacSheetFooter(confirmKey: confirmKey, cancel: cancel, action: action)
    }

    // MARK: Private

    private var macSheetFooter: MacSheetFooterHostingController? {
        children.lazy.compactMap { $0 as? MacSheetFooterHostingController }.first
    }

    private func addMacSheetFooter(
        confirmKey: SheetConfirmKey,
        cancel: (@MainActor @Sendable () -> Void)?,
        action: @escaping @MainActor @Sendable () -> Void
    ) {
        let footer = MacSheetFooterHostingController(
            rootView: MacSheetFooter(
                cancel: cancel,
                confirmTitle: l("button.done"),
                confirmKey: confirmKey,
                bindsKeys: false,
                confirm: action
            )
        )
        footer.action = action
        footer.escapeAction = cancel ?? action
        addChild(footer)
        footer.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footer.view)
        NSLayoutConstraint.activate([
            footer.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footer.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footer.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        footer.didMove(toParent: self)

        // The commands live on this controller, so they work wherever focus is inside it,
        // and leave the responder chain once another sheet is presented over it.
        let returnFlags: UIKeyModifierFlags = confirmKey == .commandReturn ? .command : []
        footer.dismissKeyCommands = [
            UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(runMacSheetFooterAction)),
            UIKeyCommand(input: "\r", modifierFlags: returnFlags, action: #selector(runMacSheetFooterAction)),
        ]
        for command in footer.dismissKeyCommands {
            command.wantsPriorityOverSystemBehavior = false
            addKeyCommand(command)
        }
    }

    private func removeMacSheetFooter() {
        guard let footer = macSheetFooter else {
            return
        }
        for command in footer.dismissKeyCommands {
            removeKeyCommand(command)
        }
        footer.willMove(toParent: nil)
        footer.view.removeFromSuperview()
        footer.removeFromParent()
        additionalSafeAreaInsets.bottom = 0
    }

    /// UIKit sends the command to the first controller in the responder chain, which can be a child of the
    /// sheet's content or a sheet presented over it, so this finds the controller that owns the command.
    /// While that controller presents something, a key the top controller didn't handle does nothing here.
    @objc
    private func runMacSheetFooterAction(_ sender: UIKeyCommand) {
        var responder: UIResponder? = self
        while let current = responder {
            if let owner = current as? UIViewController,
               let footer = owner.macSheetFooter,
               footer.dismissKeyCommands.contains(sender)
            {
                if !owner.isPresentingAnother {
                    if sender.input == UIKeyCommand.inputEscape {
                        footer.escapeAction?()
                    } else {
                        footer.action?()
                    }
                }
                return
            }
            responder = current.next
        }
    }

    /// Whether this controller, or the container it sits in, presents a sheet or popover that isn't leaving.
    var isPresentingAnother: Bool {
        var root = self
        while let parent = root.parent {
            root = parent
        }
        guard let presented = root.presentedViewController ?? presentedViewController else {
            return false
        }
        return !presented.isBeingDismissed
    }
}

/// Hosts the footer at the bottom of a UIKit sheet and insets the sheet's safe area by its height,
/// so the content scrolls clear of it.
final class MacSheetFooterHostingController: UIHostingController<MacSheetFooter> {
    // MARK: Internal

    var action: (@MainActor @Sendable () -> Void)?
    /// Cancel, or `action` in a sheet that has no Cancel.
    var escapeAction: (@MainActor @Sendable () -> Void)?
    var dismissKeyCommands: [UIKeyCommand] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.layer.zPosition = 1
        if #available(iOS 16.4, *) {
            // The parent's safe area already includes this footer; don't pad the footer by itself.
            safeAreaRegions = []
        }
        if #available(iOS 16.0, *) {
            sizingOptions = .intrinsicContentSize
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // SwiftUI content adds its platform views, such as a List's collection view, after the footer.
        view.superview?.bringSubviewToFront(view)
        let height = view.bounds.height
        if let parent, parent.additionalSafeAreaInsets.bottom != height {
            parent.additionalSafeAreaInsets.bottom = height
        }
    }
}

/// The Mac sheet footer: trailing-aligned Cancel and the confirm button, the Mac default button.
struct MacSheetFooter: View {
    // MARK: Lifecycle

    init(
        cancel: (@MainActor @Sendable () -> Void)?,
        confirmTitle: String,
        confirmKey: SheetConfirmKey,
        bindsKeys: Bool,
        confirm: @escaping @MainActor @Sendable () -> Void
    ) {
        self.cancel = cancel
        self.confirmTitle = confirmTitle
        self.confirmKey = confirmKey
        self.bindsKeys = bindsKeys
        self.confirm = confirm
    }

    // MARK: Internal

    var body: some View {
        HStack {
            Spacer()
            if let cancel {
                Button(l("button.cancel"), action: cancel)
                    .buttonStyle(.bordered)
                    .modifier(OptionalKeyboardShortcut(shortcut: bindsKeys ? .cancelAction : nil))
            }
            Button(confirmTitle, action: confirm)
                .buttonStyle(.borderedProminent)
                .modifier(OptionalKeyboardShortcut(shortcut: bindsKeys ? confirmShortcut : nil))
        }
        .padding()
        .background(alignment: .bottomLeading) {
            if bindsKeys, cancel == nil {
                // Esc closes a sheet that has no Cancel.
                Button("", action: confirm)
                    .keyboardShortcut(.cancelAction)
                    .opacity(0)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
        }
        .background(.bar)
    }

    // MARK: Private

    private let cancel: (@MainActor @Sendable () -> Void)?
    private let confirmTitle: String
    private let confirmKey: SheetConfirmKey
    private let bindsKeys: Bool
    private let confirm: @MainActor @Sendable () -> Void

    private var confirmShortcut: KeyboardShortcut {
        switch confirmKey {
        case .return: .defaultAction
        case .commandReturn: KeyboardShortcut(.return, modifiers: .command)
        }
    }
}

private struct OptionalKeyboardShortcut: ViewModifier {
    let shortcut: KeyboardShortcut?

    func body(content: Content) -> some View {
        if let shortcut {
            content.keyboardShortcut(shortcut)
        } else {
            content
        }
    }
}
