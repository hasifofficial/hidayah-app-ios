//
//  QuranSettingsView.swift
//  hidayah-app
//

import SwiftUI

/// Settings › Reading › Quran: the recitation, the translation and the
/// reader's text settings.
struct QuranSettingsView: View {
    let viewModel: SettingsViewModel

    /// One sheet with its content picked here: a second `.sheet` on a
    /// page pushed inside the Settings sheet doesn't always present.
    @State private var activeSheet: Sheet?

    private enum Sheet: Identifiable {
        case selection(SettingsSelection)
        case reading

        var id: String {
            switch self {
            case .selection(let selection):
                return selection.id
            case .reading:
                return "reading"
            }
        }
    }

    var body: some View {
        List {
            SettingsActionRow(
                icon: "speaker.wave.2.bubble",
                title: NSLocalizedString(
                    "setting_quran_recitation_title",
                    comment: ""
                ),
                value: viewModel.selectedRecitationName
            ) {
                openSelection(.recitation)
            }

            SettingsActionRow(
                icon: "globe",
                title: NSLocalizedString(
                    "setting_quran_translation_title",
                    comment: ""
                ),
                value: viewModel.selectedTranslationName
            ) {
                openSelection(.translation)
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
            NSLocalizedString("setting_reading_quran_title", comment: "")
        )
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.loadEditionsIfNeeded()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .selection(let selection):
                SelectionView(
                    title: selection.title,
                    items: viewModel.items(for: selection),
                    selectedValue: viewModel.selectedValue(for: selection),
                    onSelect: { item in
                        viewModel.select(item, for: selection)
                    }
                )
            case .reading:
                ReadingSettingsView(book: .quran)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private func openSelection(_ selection: SettingsSelection) {
        guard !viewModel.items(for: selection).isEmpty else { return }

        activeSheet = .selection(selection)
    }
}
