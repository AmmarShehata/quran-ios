//
//  CloseButton.swift
//  QuranEngine
//
//  Created by Mohamed Afifi on 2025-03-26.
//

import Localization
import SwiftUI
import UIx

public struct CloseButton: View {
    @Environment(\.dismiss) private var dismiss

    public init() { }

    /// On Mac the sheet closes from its footer instead, so the button shows nothing.
    @ViewBuilder
    public var body: some View {
        if !ProcessInfo.processInfo.isMacCatalystApp {
            button
        }
    }

    // MARK: Private

    private var button: some View {
        Button {
            dismiss()
        } label: {
            NoorSystemImage.closeCircleFilled.image
                .symbolRenderingMode(.palette)
                .font(.title)
                .foregroundStyle(Color.systemGray, Color.systemGray5)
        }
        .macFramelessButton(hoverIn: Circle())
        .accessibilityLabel(l("button.close"))
    }
}
