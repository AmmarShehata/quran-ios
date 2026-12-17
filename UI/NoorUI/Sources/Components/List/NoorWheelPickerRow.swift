//
//  NoorWheelPickerRow.swift
//
//
//  Created by Mohamed Afifi on 2026-10-01.
//

import SwiftUI
import UIx

/// A list row that shows its current value and expands an inline wheel to pick another. On Mac, a pop-up button
/// takes the wheel's place.
public struct NoorWheelPickerRow<Item: Hashable, ItemLabel: View>: View {
    // MARK: Lifecycle

    public init(
        title: String,
        image: NoorSystemImage? = nil,
        items: [Item],
        selection: Binding<Item>,
        isMac: Bool = ProcessInfo.processInfo.isMacCatalystApp,
        @ViewBuilder itemLabel: @escaping (Item) -> ItemLabel
    ) {
        self.title = title
        self.image = image
        self.items = items
        _selection = selection
        self.isMac = isMac
        self.itemLabel = itemLabel
    }

    // MARK: Public

    public var body: some View {
        if isMac {
            NoorPopUpRow(title: title, image: image) {
                picker
            }
        } else {
            wheelRows
        }
    }

    // MARK: Private

    @Binding private var selection: Item
    @State private var isExpanded = false
    @ScaledMetric private var pickerHeight: CGFloat = 150

    private let title: String
    private let image: NoorSystemImage?
    private let items: [Item]
    private let isMac: Bool
    private let itemLabel: (Item) -> ItemLabel

    private var wheelRows: some View {
        Group {
            NoorExpandableRowHeader(
                title: title,
                image: image,
                isExpanded: isExpanded,
                action: toggle
            ) {
                itemLabel(selection)
            }

            if isExpanded {
                picker
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .frame(height: pickerHeight)
                    .clipped()
            }
        }
    }

    private var picker: some View {
        Picker(title, selection: $selection) {
            ForEach(items, id: \.self) { item in
                itemLabel(item)
                    .tag(item)
            }
        }
    }

    private func toggle() {
        withAnimation(NoorAnimation.standard) {
            isExpanded.toggle()
        }
    }
}

#Preview {
    struct Container: View {
        @State var count = 1

        var body: some View {
            NoorList {
                NoorBasicSection {
                    NoorWheelPickerRow(
                        title: "Repeat Count",
                        image: .repeatVerse,
                        items: Array(1 ... 100),
                        selection: $count
                    ) { count in
                        Text("\(count)×")
                    }
                }
            }
            .noorListIconColumn()
        }
    }
    return Container()
}
