//
//  NoorPopUpRow.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI

/// A Mac list row with a title and a trailing pop-up button that shows its value, for short lists.
///
/// Optimized for Mac, UIKit draws a menu whose label is a whole row as a button that shows only the row's title.
struct NoorPopUpRow<PopUp: View>: View {
    // MARK: Lifecycle

    /// `popUp` is the row's `Picker`.
    init(title: String, image: NoorSystemImage? = nil, @ViewBuilder popUp: () -> PopUp) {
        self.title = title
        self.image = image
        self.popUp = popUp()
    }

    // MARK: Internal

    var body: some View {
        NoorValueRowLabel(title: title, image: image) {
            popUp
                .pickerStyle(.menu)
                .labelsHidden()
                .fixedSize()
        }
    }

    // MARK: Private

    private let title: String
    private let image: NoorSystemImage?
    private let popUp: PopUp
}

#Preview {
    NoorList {
        NoorBasicSection {
            NoorPopUpRow(title: "Playback Speed", image: .playbackSpeed) {
                Picker("Playback Speed", selection: .constant(1)) {
                    Text("1×").tag(1)
                }
            }
        }
    }
    .noorListIconColumn()
}
