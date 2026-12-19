//
//  MathuratSettingsView.swift
//  hidayah-app
//

import SwiftUI

/// Settings › Reading › Al-Mathurat: the edition, the translation language
/// and the reader's text settings.
struct MathuratSettingsView: View {
    /// The same model the Al-Mathurat screen uses, so a change shows there
    /// at once.
    let viewModel: MathuratViewModel

    /// One sheet with its content picked here: a second `.sheet` on a
    /// page pushed inside the Settings sheet doesn't always present.
    @State private var activeSheet: Sheet?

    private enum Sheet: String, Identifiable {
        case edition
        case language
        case reading

        var id: String { rawValue }
    }

    var body: some View {
        List {
            SettingsActionRow(
                icon: "book.closed",
                title: NSLocalizedString(
                    "setting_mathurat_edition_title",
                    comment: ""
                ),
                value: NSLocalizedString(viewModel.edition.titleKey, comment: "")
            ) {
                activeSheet = .edition
            }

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
            NSLocalizedString("setting_reading_mathurat_title", comment: "")
        )
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .edition:
                SelectionView(
                    title: NSLocalizedString("mathurat_choose_edition", comment: ""),
                    items: MathuratEdition.allCases.map {
                        ItemSelector(
                            title: NSLocalizedString($0.titleKey, comment: ""),
                            value: $0.rawValue,
                            item: nil
                        )
                    },
                    selectedValue: viewModel.edition.rawValue,
                    onSelect: { item in
                        guard let edition = MathuratEdition(rawValue: item.value) else { return }

                        viewModel.setEdition(edition)
                    }
                )
            case .language:
                SelectionView(
                    title: NSLocalizedString("mathurat_translation_language", comment: ""),
                    items: MathuratLanguage.allCases.map {
                        ItemSelector(title: $0.nativeName, value: $0.rawValue, item: nil)
                    },
                    selectedValue: viewModel.language.rawValue,
                    onSelect: { item in
                        guard let language = MathuratLanguage(rawValue: item.value) else { return }

                        viewModel.setLanguage(language)
                    }
                )
            case .reading:
                ReadingSettingsView(book: .mathurat)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}
