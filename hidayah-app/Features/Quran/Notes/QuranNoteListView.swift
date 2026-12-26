//
//  QuranNoteListView.swift
//  hidayah-app
//

import SwiftUI

/// Every note the reader has written, searchable by its text, the surah or
/// a reference such as "18:10".
struct QuranNoteListView: View {
    @Bindable var viewModel: QuranNoteListViewModel
    var onSelect: ((QuranNoteItem) -> Void)? = nil
    var onOpenSettings: (() -> Void)? = nil

    @Environment(\.openReading) private var openReading
    @State private var editingItem: QuranNoteItem?

    var body: some View {
        Group {
            if viewModel.notes.isEmpty {
                emptyState
            } else if viewModel.filteredNotes.isEmpty {
                ContentUnavailableView.search(text: viewModel.query)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.appBackground)
            } else {
                list
            }
        }
        .searchable(
            text: $viewModel.query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text(NSLocalizedString("quran_note_list_search_prompt", comment: ""))
        )
        .navigationTitle(NSLocalizedString("quran_note_list_header_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    onOpenSettings?()
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.primary)
                }
            }
        }
        .navigationDestination(item: $editingItem) { item in
            QuranNoteEditorView(
                target: item.editorTarget,
                onSave: { viewModel.save($0, for: item) },
                onDelete: { viewModel.delete(item) }
            )
        }
        .onAppear {
            viewModel.refresh()
        }
        // Notes can change in the surah open beside the list.
        .onReceive(NotificationCenter.default.publisher(for: .quranMarksDidChange)) { _ in
            viewModel.refresh()
        }
    }

    private func isOpen(_ item: QuranNoteItem) -> Bool {
        guard case .surahDetail(let number, _, let ayah) = openReading else { return false }
        return item.note.surahNumber == number && item.note.numberInSurah == ayah
    }

    private var list: some View {
        List {
            if !viewModel.isSearching {
                summary
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 6, trailing: 0))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            ForEach(viewModel.filteredNotes) { item in
                Button {
                    onSelect?(item)
                } label: {
                    QuranNoteRow(item: item)
                        .openRow(isOpen(item))
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        viewModel.delete(item)
                    } label: {
                        Label(
                            NSLocalizedString("common_delete", comment: ""),
                            systemImage: "trash"
                        )
                    }
                    // Red, not the app's green tint.
                    .tint(.red)

                    Button {
                        editingItem = item
                    } label: {
                        Label(
                            NSLocalizedString("common_edit", comment: ""),
                            systemImage: "pencil"
                        )
                    }
                    .tint(.lightGreen)
                }
                .contextMenu {
                    Button {
                        editingItem = item
                    } label: {
                        Label(
                            NSLocalizedString("common_edit", comment: ""),
                            systemImage: "pencil"
                        )
                    }

                    Button(role: .destructive) {
                        viewModel.delete(item)
                    } label: {
                        Label(
                            NSLocalizedString("common_delete", comment: ""),
                            systemImage: "trash"
                        )
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.appBackground)
        .contentMargins(.bottom, 100, for: .scrollContent)
    }

    private var summary: some View {
        HStack(spacing: 12) {
            IllustrationImage(name: Illustration.note, size: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(NSLocalizedString("quran_note_list_saved_title", comment: ""))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.title)

                Text(
                    viewModel.notes.count == 1
                        ? NSLocalizedString("quran_note_list_count_one", comment: "")
                        : String(
                            format: NSLocalizedString("quran_note_list_count_format", comment: ""),
                            viewModel.notes.count
                        )
                )
                .font(.system(size: 12))
                .foregroundColor(.textGray)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.lightGreen.opacity(0.14), Color.backgroundGray],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.lightGreen.opacity(0.16), lineWidth: 1)
        }
        .padding(.horizontal, 16)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label {
                Text(NSLocalizedString("quran_note_list_empty_title", comment: ""))
            } icon: {
                IllustrationImage(name: Illustration.note, size: Illustration.emptyStateSize)
            }
        } description: {
            Text(NSLocalizedString("quran_note_list_empty_subtitle", comment: ""))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.appBackground)
    }
}

/// One note: where it is, when it was last edited, and its first lines.
struct QuranNoteRow: View {
    let item: QuranNoteItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(item.note.updatedAt, format: .relative(presentation: .named))
                    .font(.system(size: 11))
                    .foregroundColor(.textGray)
                    .lineLimit(1)
            }

            Text(item.note.text)
                .font(.system(size: 14))
                .foregroundColor(.title.opacity(0.85))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.backgroundGray)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
