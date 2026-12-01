//
//  ReadingDetails.swift
//
//
//  Created by Mohamed Afifi on 2023-02-14.
//

import Localization
import NoorUI
import SwiftUI

struct ReadingDetails<Value: Hashable, ImageView: View>: View {
    // MARK: Internal

    let reading: ReadingInfo<Value>
    let imageView: ImageView
    let useAction: () -> Void
    let closeAction: () -> Void

    @ScaledMetric var cornerRadius = Dimensions.cornerRadius

    var body: some View {
        NavigationView {
            ScrollView {
                VStack {
                    setCurrentMushafButton
                        .padding(.top)

                    Text(reading.description)
                        .padding(.top)

                    propertiesList
                        .padding(.top)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ReadingImage(imageView: imageView)
                        .padding(.top)

                    setCurrentMushafButton
                        .padding(.top)
                }
                .padding(.horizontal)
            }
            .navigationTitle(reading.title)
            .navigationBarTitleDisplayMode(.inline)
            .readingDetailsActions(
                select: setCurrentMushafBarButton,
                close: closeButton,
                useAction: useAction,
                closeAction: closeAction
            )
        }
    }

    // MARK: Private

    private var propertiesList: some View {
        VStack {
            ForEach(reading.properties, id: \.self) { property in
                HStack(alignment: .top) {
                    switch property.type {
                    case .supports:
                        NoorSystemImage.readingFeatureSupported.image
                            .foregroundColor(Color.accentColor)
                    case .lacks:
                        NoorSystemImage.readingFeatureMissing.image
                            .foregroundColor(Color.red)
                    }
                    Text(property.property)
                    Spacer()
                }
            }
        }
    }

    private var setCurrentMushafBarButton: some View {
        Button(action: useAction) {
            Text(l("reading.selector.selectMushaf.short"))
        }
    }

    private var closeButton: some View {
        Button(action: closeAction) {
            NoorSystemImage.closeCircle.image
        }
        .accentColor(.label)
        .macFramelessButton(hoverIn: Circle())
    }

    private var setCurrentMushafButton: some View {
        Button(action: useAction) {
            HStack {
                Spacer()
                Text(l("reading.selector.selectMushaf.long"))
                    .foregroundColor(.onAccent)
                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(
                                colors: [Color.accentColor, Color.accentColor.opacity(0.7)]
                            ),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .macHoverHighlight(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct ReadingDetails_Previews: PreviewProvider {
    struct Preview: View {
        // MARK: Internal

        let reading: ReadingInfo = ReadingInfoTestData.readings[0]

        var body: some View {
            ReadingDetails(
                reading: reading,
                imageView: imageView,
                useAction: {},
                closeAction: {}
            )
        }

        // MARK: Private

        private var imageView: some View {
            Image(uiImage: UIImage(contentsOfFile: testResourceURL("images/page604.png").absoluteString)!)
                .resizable()
                .aspectRatio(contentMode: .fit)
        }
    }

    // MARK: Internal

    static var previews: some View {
        Preview()
    }
}

private extension View {
    /// On Mac, Cancel and Select sit in the sheet footer; elsewhere, Select leads and × trails the bar.
    @ViewBuilder
    func readingDetailsActions(
        select: some View,
        close: some View,
        useAction: @escaping () -> Void,
        closeAction: @escaping () -> Void
    ) -> some View {
        if ProcessInfo.processInfo.isMacCatalystApp {
            macSheetFooter(
                cancel: { closeAction() },
                confirmTitle: l("reading.selector.selectMushaf.short"),
                confirm: { useAction() }
            )
        } else {
            navigationBarItems(leading: select, trailing: close)
        }
    }
}
