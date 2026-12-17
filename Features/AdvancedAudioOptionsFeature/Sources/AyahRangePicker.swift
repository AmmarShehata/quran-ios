//
//  AyahRangePicker.swift
//  Quran
//

import Localization
import NoorUI
import QuranKit
import QuranLocalization
import SwiftUI
import UIx

@MainActor
struct AyahRangePicker: View {
    let fromVerse: AyahNumber
    let toVerse: AyahNumber
    let updateFromVerseTo: ItemAction<AyahNumber>
    let updateToVerseTo: ItemAction<AyahNumber>

    @State private var expandedBoundary: Boundary?

    var body: some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            NoorPopUpRow(title: l("audio.range.from"), image: .rangeStart) {
                AyahPopUps(selection: fromVerse, minimum: nil, onSelection: updateFromVerseTo)
            }
            NoorPopUpRow(title: l("audio.range.to"), image: .rangeEnd) {
                AyahPopUps(selection: toVerse, minimum: fromVerse, onSelection: updateToVerseTo)
            }
        } else {
            wheelRows
        }
    }

    private var wheelRows: some View {
        Group {
            BoundaryRow(
                title: l("audio.range.from"),
                image: .rangeStart,
                verse: fromVerse,
                isExpanded: expandedBoundary == .from
            ) {
                toggle(.from)
            }

            if expandedBoundary == .from {
                AyahWheelPicker(
                    selection: fromVerse,
                    minimum: nil,
                    onSelection: updateFromVerseTo
                )
            }

            BoundaryRow(
                title: l("audio.range.to"),
                image: .rangeEnd,
                verse: toVerse,
                isExpanded: expandedBoundary == .to
            ) {
                toggle(.to)
            }

            if expandedBoundary == .to {
                AyahWheelPicker(
                    selection: toVerse,
                    minimum: fromVerse,
                    onSelection: updateToVerseTo
                )
            }
        }
    }

    private func toggle(_ boundary: Boundary) {
        withAnimation(NoorAnimation.standard) {
            expandedBoundary = expandedBoundary == boundary ? nil : boundary
        }
    }
}

private extension AyahRangePicker {
    enum Boundary {
        case from
        case to
    }
}

@MainActor
private struct BoundaryRow: View {
    let title: String
    let image: NoorSystemImage
    let verse: AyahNumber
    let isExpanded: Bool
    let action: @MainActor () -> Void

    var body: some View {
        NoorExpandableRowHeader(
            title: title,
            image: image,
            isExpanded: isExpanded,
            accessibilityValue: verse.localizedName,
            action: action
        ) {
            let reference: MultipartText = "\(ayah: verse)"
            reference
                .view(ofSize: .body, allowsWrapping: false)
        }
    }
}

@MainActor
private struct AyahWheelPicker: View {
    let selection: AyahNumber
    let minimum: AyahNumber?
    let onSelection: ItemAction<AyahNumber>

    @ScaledMetric private var pickerHeight: CGFloat = 150
    @ScaledMetric private var ayahPickerWidth: CGFloat = 120

    private var model: AyahWheelPickerModel {
        AyahWheelPickerModel(selection: selection, minimum: minimum)
    }

    var body: some View {
        HStack(spacing: 0) {
            Picker(l("surah"), selection: model.suraBinding(onSelection)) {
                ForEach(model.suras) { sura in
                    let reference: MultipartText = "\(sura.localizedSuraNumber). \(sura: sura)"
                    reference
                        .view(ofSize: .body, allowsWrapping: false)
                        .tag(sura)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .clipped()

            Divider()

            Picker(l("ayah"), selection: model.ayahBinding(onSelection)) {
                ForEach(model.ayahs, id: \.self) { ayah in
                    Text(ayah.localizedAyahNumber)
                        .tag(ayah)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .frame(width: ayahPickerWidth)
            .clipped()
            .id(selection.sura)
        }
        .frame(height: pickerHeight)
    }
}

/// The surah and ayah as two pop-up buttons, for Mac.
@MainActor
private struct AyahPopUps: View {
    let selection: AyahNumber
    let minimum: AyahNumber?
    let onSelection: ItemAction<AyahNumber>

    private var model: AyahWheelPickerModel {
        AyahWheelPickerModel(selection: selection, minimum: minimum)
    }

    var body: some View {
        Picker(l("surah"), selection: model.suraBinding(onSelection)) {
            ForEach(model.suras) { sura in
                // Native menus draw only plain text, not a decorated sura name.
                Text("\(sura.localizedSuraNumber). \(sura.localizedName())")
                    .tag(sura)
            }
        }
        Picker(l("ayah"), selection: model.ayahBinding(onSelection)) {
            ForEach(model.ayahs, id: \.self) { ayah in
                Text(ayah.localizedAyahNumber)
                    .tag(ayah)
            }
        }
        .id(selection.sura)
    }
}

struct AyahWheelPickerModel {
    let selection: AyahNumber
    let minimum: AyahNumber?

    var suras: [Sura] {
        selection.quran.suras.filter { sura in
            guard let minimum else { return true }
            return sura >= minimum.sura
        }
    }

    var ayahs: [AyahNumber] {
        selection.sura.verses.filter { ayah in
            guard let minimum, minimum.sura == selection.sura else { return true }
            return ayah >= minimum
        }
    }

    func selecting(sura: Sura) -> AyahNumber {
        let firstAyah = if let minimum, minimum.sura == sura {
            minimum.ayah
        } else {
            sura.firstVerse.ayah
        }
        let ayah = min(max(selection.ayah, firstAyah), sura.lastVerse.ayah)
        return AyahNumber(sura: sura, ayah: ayah)!
    }
}

@MainActor
private extension AyahWheelPickerModel {
    func suraBinding(_ onSelection: @escaping ItemAction<AyahNumber>) -> Binding<Sura> {
        Binding(
            get: { selection.sura },
            set: { onSelection(selecting(sura: $0)) }
        )
    }

    func ayahBinding(_ onSelection: @escaping ItemAction<AyahNumber>) -> Binding<AyahNumber> {
        Binding(
            get: { selection },
            set: { onSelection($0) }
        )
    }
}
