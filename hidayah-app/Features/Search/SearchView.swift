//
//  SearchView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct SearchView: View {
    let viewModel: SearchViewModel

    @Environment(\.featureAvailability) private var availability

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.surahList.isEmpty {
                List {
                    ForEach(0..<10, id: \.self) { _ in
                        ListRowPlaceholder()
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
            } else if viewModel.keyword.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty {
                messageState(title: "search_idle_title", subtitle: "search_idle_subtitle")
            } else if surahResults.isEmpty
                        && bookmarkResults.isEmpty
                        && noteResults.isEmpty
                        && mathuratResults.isEmpty
                        && hisnResults.isEmpty {
                messageState(title: "search_empty_title", subtitle: "search_empty_subtitle")
            } else {
                List {
                    if !bookmarkResults.isEmpty {
                        Section {
                            ForEach(bookmarkResults) { item in
                                Button {
                                    viewModel.onSelectBookmark?(item)
                                } label: {
                                    SurahListRowView(
                                        title: item.surah.englishName ?? "",
                                        subtitle: String(
                                            format: NSLocalizedString(
                                                "bookmark_list_subtitle",
                                                comment: ""
                                            ),
                                            String(item.bookmark.numberInSurah)
                                        ),
                                        arabicTitle: item.surah.name ?? "",
                                        surahNumber: item.surah.number
                                    )
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        } header: {
                            sectionHeader("search_bookmarked_surah_section_title")
                        }
                    }

                    if !noteResults.isEmpty {
                        Section {
                            ForEach(noteResults) { item in
                                Button {
                                    viewModel.onSelectNote?(item)
                                } label: {
                                    QuranNoteRow(item: item)
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        } header: {
                            sectionHeader("search_note_section_title")
                        }
                    }

                    if !surahResults.isEmpty {
                        Section {
                            ForEach(surahResults, id: \.number) { surah in
                                Button {
                                    viewModel.onSelectSurah?(surah)
                                } label: {
                                    SurahListRowView(
                                        title: surah.englishName ?? "",
                                        subtitle: subtitle(for: surah),
                                        arabicTitle: surah.name ?? "",
                                        surahNumber: surah.number
                                    )
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        } header: {
                            sectionHeader("search_surah_section_title")
                        }
                    }

                    if !mathuratResults.isEmpty {
                        Section {
                            ForEach(mathuratResults) { entry in
                                Button {
                                    viewModel.onSelectMathurat?(entry)
                                } label: {
                                    SurahListRowView(
                                        title: mathuratTitle(for: entry),
                                        subtitle: entry.translation,
                                        arabicTitle: "",
                                        badgeText: String(entry.order)
                                    )
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        } header: {
                            sectionHeader("search_mathurat_section_title")
                        }
                    }

                    if !hisnResults.isEmpty {
                        Section {
                            ForEach(hisnResults) { chapter in
                                Button {
                                    viewModel.onSelectHisn?(chapter)
                                } label: {
                                    HisnChapterRow(chapter: chapter)
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        } header: {
                            sectionHeader("search_hisn_section_title")
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    // Results only from features the feature flags leave on.

    private var surahResults: [SurahListResponse] {
        availability.isEnabled(.quran) ? viewModel.filteredSurahList : []
    }

    private var bookmarkResults: [SearchBookmark] {
        availability.isEnabled(.quran) ? viewModel.filteredBookmarkedSurahs : []
    }

    private var noteResults: [QuranNoteItem] {
        availability.isEnabled(.quran) ? viewModel.filteredNotes : []
    }

    private var mathuratResults: [MathuratEntry] {
        availability.isEnabled(.mathurat) ? viewModel.filteredMathurat : []
    }

    private var hisnResults: [HisnChapter] {
        availability.isEnabled(.hisn) ? viewModel.filteredHisn : []
    }

    /// Shown before anything is typed (what Search covers) and when nothing
    /// matches (what to try instead).
    private func messageState(title: String, subtitle: String) -> some View {
        ContentUnavailableView {
            Label {
                Text(NSLocalizedString(title, comment: ""))
            } icon: {
                IllustrationImage(name: Illustration.search, size: Illustration.emptyStateSize)
            }
        } description: {
            Text(NSLocalizedString(subtitle, comment: ""))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func sectionHeader(_ key: String) -> some View {
        Text(NSLocalizedString(key, comment: ""))
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.title)
            .textCase(nil)
    }

    private func mathuratTitle(for entry: MathuratEntry) -> String {
        entry.title ?? String(
            format: NSLocalizedString("mathurat_entry_fallback_title", comment: ""),
            entry.order
        )
    }

    private func subtitle(for surah: SurahListResponse) -> String {
        let origin = surah.revelationType?.lowercased() == "meccan"
            ? NSLocalizedString("quran_revelation_makkan", comment: "")
            : NSLocalizedString("quran_revelation_madani", comment: "")

        return String(
            format: NSLocalizedString(
                "surah_list_subtitle",
                comment: ""
            ),
            origin,
            String(surah.numberOfAyahs ?? 0)
        )
    }
}
