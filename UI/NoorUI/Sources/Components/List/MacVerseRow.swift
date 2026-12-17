//
//  MacVerseRow.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Localization
import QuranKit
import QuranText
import SwiftUI
import UIx

/// A row of a Mac `NoorList` that puts what the user saved beside the Quran text it's about, such as a note or a
/// page bookmark. A click opens it; right-click also has Delete when the row can be deleted.
public struct MacVerseRow: View {
    public enum Marker {
        /// A bar in a highlight color.
        case color(Color)
        case image(NoorSystemImage, color: Color)
    }

    // MARK: Lifecycle

    /// `edit` adds a pencil button, and Edit Note to the right-click menu.
    public init(
        marker: Marker,
        title: MultipartText,
        details: MultipartText,
        quranText: MultipartText?,
        open: @escaping Action,
        edit: Action? = nil
    ) {
        self.marker = marker
        self.title = title
        self.details = details
        self.quranText = quranText
        self.open = open
        self.edit = edit
    }

    // MARK: Public

    public var body: some View {
        HStack(spacing: columnSpacing) {
            HStack {
                markerView

                VStack(alignment: .leading, spacing: detailsSpacing) {
                    title.view(ofSize: .body)
                        .lineLimit(3)
                        .truncationMode(.tail)
                    details.view(ofSize: .footnote)
                        .foregroundColor(.secondaryLabel)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            quranTextView
                .frame(maxWidth: .infinity)

            if let edit {
                Button(action: edit) {
                    NoorSystemImage.edit.image
                        .foregroundColor(.secondaryLabel)
                        .padding(buttonPadding)
                        .contentShape(Circle())
                }
                .macFramelessButton(hoverIn: Circle())
                .accessibilityLabel(l("ayah.menu.edit-note"))
            }
        }
        .padding(.vertical, verticalPadding)
        .contentShape(Rectangle())
        .foregroundColor(.primary)
        .macHoverListRow()
        // Not a Button around the row, which would take the pencil's clicks.
        .onTapGesture(perform: open)
        .accessibilityAction(.default, open)
        .accessibilityAddTraits(.isButton)
        .noorItemContextMenu(open: open, editNote: edit)
    }

    // MARK: Private

    @ScaledMetric private var columnSpacing = 24.0
    @ScaledMetric private var detailsSpacing = 4.0
    @ScaledMetric private var verticalPadding = 6.0
    @ScaledMetric private var buttonPadding = 6.0
    @ScaledMetric private var barWidth = 4.0

    private let marker: Marker
    private let title: MultipartText
    private let details: MultipartText
    private let quranText: MultipartText?
    private let open: Action
    private let edit: Action?

    @ViewBuilder
    private var markerView: some View {
        switch marker {
        case .color(let color):
            Capsule()
                .fill(color)
                .frame(width: barWidth)
                .accessibilityHidden(true)
        case .image(let image, let color):
            NoorListIcon {
                image.image
                    .foregroundColor(color)
            }
        }
    }

    /// Quran text starts at the right edge in every language.
    private var quranTextView: some View {
        HStack {
            quranText?.view(ofSize: .caption)
                .foregroundColor(.secondaryLabel)
            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    let quran = Quran.hafsMadani1405
    let text: QuranText = "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ"
    return NoorList {
        MacVerseRow(
            marker: .color(.purple),
            title: "Worship and asking for help come together in this ayah.",
            details: "\(ayah: quran.suras[0].verses[4]) · Page 1 · 2 days ago",
            quranText: "\(quran: text, font: .uthmanicHafs, color: .clear, lineLimit: 2)",
            open: {},
            edit: {}
        )
        MacVerseRow(
            marker: .image(.bookmark, color: .red),
            title: "\(sura: quran.suras[0])",
            details: "Page 1 · 2 days ago",
            quranText: "\(quran: text, font: .uthmanicHafs, color: .clear, lineLimit: 1)",
            open: {}
        )
    }
}
