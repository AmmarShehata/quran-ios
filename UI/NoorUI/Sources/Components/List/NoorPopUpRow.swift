//
//  NoorPopUpRow.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI

/// A Mac list row with a title and trailing pop-up buttons that show their values.
///
/// Optimized for Mac, UIKit crashes on wheel pickers, and draws a menu with a whole row as its label as a button that
/// shows only the row's title.
public struct NoorPopUpRow<PopUps: View>: View {
    // MARK: Lifecycle

    /// `popUps` are the row's `Picker`s.
    public init(title: String, image: NoorSystemImage? = nil, @ViewBuilder popUps: () -> PopUps) {
        self.title = title
        self.image = image
        self.popUps = popUps()
    }

    // MARK: Public

    public var body: some View {
        NoorValueRowLabel(title: title, image: image) {
            HStack {
                popUps
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .fixedSize()
        }
    }

    // MARK: Private

    private let title: String
    private let image: NoorSystemImage?
    private let popUps: PopUps
}

#Preview {
    NoorList {
        NoorBasicSection {
            NoorPopUpRow(title: "From", image: .rangeStart) {
                Picker("Surah", selection: .constant(1)) {
                    Text("1. Al-Fatihah").tag(1)
                }
                Picker("Ayah", selection: .constant(7)) {
                    Text("7").tag(7)
                }
            }
        }
    }
    .noorListIconColumn()
}
