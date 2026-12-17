//
//  NoorWheelPicker.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import SwiftUI

/// A wheel to pick from many items, such as the ayahs of a surah. On Mac, where UIKit crashes on wheels, it's a
/// scrolling list that opens at the selected item. Callers set the height.
public struct NoorWheelPicker<Item: Hashable, ItemLabel: View>: View {
    // MARK: Lifecycle

    public init(
        title: String,
        items: [Item],
        selection: Binding<Item>,
        isMac: Bool = ProcessInfo.processInfo.isMacCatalystApp,
        @ViewBuilder itemLabel: @escaping (Item) -> ItemLabel
    ) {
        self.title = title
        self.items = items
        _selection = selection
        self.isMac = isMac
        self.itemLabel = itemLabel
    }

    // MARK: Public

    public var body: some View {
        if isMac {
            list
        } else {
            Picker(title, selection: $selection) {
                ForEach(items, id: \.self) { item in
                    itemLabel(item)
                        .tag(item)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
        }
    }

    // MARK: Private

    @Binding private var selection: Item
    @ScaledMetric private var rowHeight: CGFloat = 28
    @ScaledMetric private var cornerRadius: CGFloat = 6

    private let title: String
    private let items: [Item]
    private let isMac: Bool
    private let itemLabel: (Item) -> ItemLabel

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(items, id: \.self) { item in
                        row(item)
                    }
                }
                .padding(.horizontal, 8)
            }
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func row(_ item: Item) -> some View {
        let isSelected = item == selection
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        return Button {
            selection = item
        } label: {
            itemLabel(item)
                .foregroundColor(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .frame(height: rowHeight)
                .background(isSelected ? Color.accentColor : .clear, in: shape)
                .contentShape(shape)
        }
        .macFramelessButton(hoverIn: shape)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    struct Container: View {
        @State var ayah = 255

        var body: some View {
            HStack {
                ForEach([false, true], id: \.self) { isMac in
                    NoorWheelPicker(title: "Ayah", items: Array(1 ... 286), selection: $ayah, isMac: isMac) {
                        Text("\($0)")
                    }
                }
            }
            .frame(height: 150)
        }
    }
    return Container()
}
