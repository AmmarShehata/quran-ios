//
//  GoToView.swift
//
//
//  Created by Ammar Shehata on 2026-12-17.
//

import Localization
import NoorUI
import QuranKit
import QuranLocalization
import QuranTextKit
import SwiftUI

/// The Mac's "Go to Page or Sura" sheet: a text field and the places it can mean.
struct GoToView: View {
    // MARK: Internal

    @ObservedObject var viewModel: GoToViewModel

    var body: some View {
        VStack(alignment: .leading) {
            Text(l("menu.mac.go-to"))
                .font(.headline)
            TextField(l("menu.mac.go-to"), text: $viewModel.text)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .focused($isFieldFocused)
                // The field takes Return before the footer's default button sees it.
                .onSubmit { viewModel.openSelection() }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(viewModel.locations, id: \.self) { location in
                    row(location)
                }
            }
            Spacer(minLength: 0)
        }
        .padding()
        .frame(width: width, height: height)
        .macSheetFooter(
            cancel: { viewModel.cancel() },
            confirmTitle: l("menu.mac.go"),
            confirm: { viewModel.openSelection() }
        )
        .onAppear { isFieldFocused = true }
    }

    // MARK: Private

    @FocusState private var isFieldFocused: Bool

    @ScaledMetric private var width = 340
    /// Fits the title, the field and every row, so the sheet keeps its size while typing.
    @ScaledMetric private var height = 220
    @ScaledMetric private var rowPadding = 5
    @ScaledMetric private var cornerRadius = 5

    private func row(_ location: QuranLocation) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        let isSelected = location == viewModel.selection
        return Button {
            viewModel.open(location: location)
        } label: {
            title(location).view(ofSize: .body)
                .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : Color.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(rowPadding)
                .background(isSelected ? Color.accentColor : .clear, in: shape)
                .contentShape(shape)
        }
        .macFramelessButton(hoverIn: shape)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func title(_ location: QuranLocation) -> MultipartText {
        switch location {
        case .page(let page): .text(page.localizedName)
        case .sura(let sura): "\(sura: sura)"
        case .ayah(let ayah): "\(ayah: ayah)"
        }
    }
}

#Preview {
    GoToView(viewModel: {
        let viewModel = GoToViewModel(quran: .hafsMadani1405, open: { _ in }, cancel: {})
        viewModel.text = "36"
        return viewModel
    }())
}
