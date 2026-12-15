//
//  HisnSettingsView.swift
//  hidayah-app
//

import SwiftUI

/// Settings › Reading › Hisnul Muslim: the translation language and the
/// reader's text settings.
struct HisnSettingsView: View {
    /// The same model the Hisnul Muslim screens use, so a new language
    /// shows there at once.
    let viewModel: HisnulMuslimViewModel

    /// One sheet with its content picked here: a second `.sheet` on a
    /// page pushed inside the Settings sheet doesn't always present.
    @State private var activeSheet: Sheet?

    private enum Sheet: String, Identifiable {
        case language
        case reading

        var id: String { rawValue }
    }

    var body: some View {
        List {
            SettingsActionRow(
                icon: "globe",
                title: NSLocalizedString(
                    "setting_quran_translation_title",
                    comment: ""
                ),
                value: viewModel.language.nativeName
            ) {
                activeSheet = .language
            }

            SettingsActionRow(
                icon: "textformat.size",
                title: NSLocalizedString(
                    "setting_quran_font_size_title",
                    comment: ""
                )
            ) {
                activeSheet = .reading
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.sheetBackground)
        .navigationTitle(
            NSLocalizedString("setting_reading_hisn_title", comment: "")
        )
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .language:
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
            case .reading:
                ReadingSettingsView(book: .hisn)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}
