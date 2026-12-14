//
//  HisnLanguageButton.swift
//  hidayah-app
//

import SwiftUI

/// The translation picker in a Hisnul Muslim header card, like the Quran
/// reader's: shows the chosen language and opens a list to change it.
struct HisnLanguageButton: View {
    let viewModel: HisnulMuslimViewModel

    @State private var showingPicker = false

    var body: some View {
        ReaderSelectionButton(
            icon: "globe",
            title: viewModel.language.nativeName
        ) {
            showingPicker = true
        }
        .accessibilityHint(NSLocalizedString("hisn_translation_language", comment: ""))
        .sheet(isPresented: $showingPicker) {
            SelectionView(
                title: NSLocalizedString("hisn_translation_language", comment: ""),
                items: HisnLanguage.allCases.map {
                    ItemSelector(title: $0.nativeName, value: $0.rawValue, item: nil)
                },
                selectedValue: viewModel.language.rawValue,
                onSelect: { item in
                    guard let language = HisnLanguage(rawValue: item.value) else { return }
                    viewModel.setLanguage(language)
                }
            )
        }
    }
}
