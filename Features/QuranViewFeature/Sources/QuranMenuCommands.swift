//
//  QuranMenuCommands.swift
//
//
//  Created by Ammar Shehata on 2026-11-27.
//

import Foundation

/// Reader actions that menu bar commands send through the responder chain.
/// A command is enabled only while the reader is on screen and can perform it.
@MainActor
@objc
public protocol QuranMenuCommands {
    func showNextPage(_ sender: Any?)
    func showPreviousPage(_ sender: Any?)
    func toggleTranslation(_ sender: Any?)
    func toggleTwoPages(_ sender: Any?)
    func toggleWordPointer(_ sender: Any?)
    func showThemeSettings(_ sender: Any?)
    func togglePlayback(_ sender: Any?)
    func stopPlayback(_ sender: Any?)
    func playNextVerse(_ sender: Any?)
    func playPreviousVerse(_ sender: Any?)
}
