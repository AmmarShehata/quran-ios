//
//  MacReopenHandler.swift
//
//
//  Created by Ammar Shehata on 2026-12-02.
//

import Foundation
import UIKit
import VLogging

/// Brings the main window back on a Dock click, even when only the Settings window is open.
///
/// macOS asks an app to reopen with a "reopen application" Apple event. Catalyst handles it only
/// when no window is visible, so with Settings open a Dock click did nothing. AppKit's
/// `NSAppleEventManager` isn't exposed to Catalyst, so the handler is installed through the runtime.
@MainActor
public enum MacReopenHandler {
    // MARK: Public

    /// Call when the app finishes launching. AppKit installs its own handler after UIKit's
    /// launch callback, so this one goes in on the next run loop turn to replace it.
    public static func install() {
        guard ProcessInfo.processInfo.isMacCatalystApp else {
            return
        }
        DispatchQueue.main.async { installNow() }
    }

    // MARK: Private

    private static func installNow() {
        guard
            let managerClass = NSClassFromString("NSAppleEventManager") as? NSObject.Type
        else {
            return
        }
        let sharedSelector = NSSelectorFromString("sharedAppleEventManager")
        guard managerClass.responds(to: sharedSelector),
              let manager = managerClass.perform(sharedSelector)?.takeUnretainedValue() as? NSObject
        else {
            logger.error("Reopen: no Apple event manager")
            return
        }
        let setSelector = NSSelectorFromString("setEventHandler:andSelector:forEventClass:andEventID:")
        guard manager.responds(to: setSelector) else {
            logger.error("Reopen: Apple event manager can't take handlers")
            return
        }
        typealias SetEventHandler = @convention(c) (NSObject, Selector, NSObject, Selector, UInt32, UInt32) -> Void
        let setEventHandler = unsafeBitCast(manager.method(for: setSelector), to: SetEventHandler.self)
        setEventHandler(manager, setSelector, target, #selector(Target.handleReopen(_:withReplyEvent:)), coreEventClass, reopenEventID)
    }

    private final class Target: NSObject {
        @objc
        func handleReopen(_ event: NSObject?, withReplyEvent reply: NSObject?) {
            MainActor.assumeIsolated {
                MacReopenHandler.showMainWindow()
            }
        }
    }

    private static let target = Target()

    /// 'aevt' and 'rapp': kCoreEventClass and kAEReopenApplication.
    private static let coreEventClass: UInt32 = 0x6165_7674
    private static let reopenEventID: UInt32 = 0x7261_7070

    /// Brings the main window forward, or opens one if none is open.
    private static func showMainWindow() {
        guard #available(iOS 17.0, *) else {
            return
        }
        let mainSession = UIApplication.shared.openSessions.first {
            $0.configuration.name == MainSceneGuard.configurationName
        }
        let request = mainSession.map { UISceneSessionActivationRequest(session: $0) }
            ?? UISceneSessionActivationRequest(role: .windowApplication)
        UIApplication.shared.activateSceneSession(for: request) { error in
            logger.error("Reopen: showing the main window failed \(error)")
        }
    }
}
