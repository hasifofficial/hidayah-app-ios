//
//  SurahListView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct SurahListView: View {
    let viewModel: SurahListViewModel
    var onSelect: ((SurahListResponse) -> Void)? = nil
    var onOpenBookmarks: (() -> Void)? = nil
    var onOpenNotes: (() -> Void)? = nil
    var onOpenLastRead: ((LastReadSurah) -> Void)? = nil
    var onOpenSettings: (() -> Void)? = nil

    @Environment(\.quickAccessSurahNumbers) private var quickAccessSurahNumbers
    @Environment(\.openReading) private var openReading

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.surahs.isEmpty {
                loadingState
            } else if viewModel.surahs.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        if let lastRead = viewModel.lastRead {
                            ContinueReadingCard(lastRead: lastRead) {
                                onOpenLastRead?(lastRead)
                            }
                            .loadAnimation()
                            .padding(.bottom, 12)
                        }

                        if !quickSurahs.isEmpty {
                            quickAccess
                                .loadAnimation()
                                .padding(.bottom, 10)
                        }

                        listHeader
                            .loadAnimation(delay: 0.05)
                            .padding(.bottom, 6)

                        ForEach(
                            Array(viewModel.surahs.enumerated()),
                            id: \.offset
                        ) { index, surah in
                            Button {
                                onSelect?(surah)
                            } label: {
                                SurahListRowView(
                                    title: surah.englishName ?? "",
                                    subtitle: surah.originAndVerses,
                                    arabicTitle: surah.name ?? "",
                                    surahNumber: surah.number ?? index + 1,
                                    badgeText: String(surah.number ?? index + 1)
                                )
                                .openRow(isOpen(surah))
                            }
                            .buttonStyle(.plain)
                            .loadAnimation(
                                delay: min(Double(index) * 0.025, 0.3),
                                offset: 10
                            )
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
                .background(.appBackground)
                .refreshable {
                    await viewModel.refresh()
                }
            }
        }
        .navigationTitle(
            NSLocalizedString(
                "surah_list_header_title",
                comment: ""
            )
        )
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    onOpenBookmarks?()
                } label: {
                    Image(systemName: "bookmark")
                        .foregroundColor(.primary)
                }
                .accessibilityLabel(
                    NSLocalizedString(
                        "bookmark_list_header_title",
                        comment: ""
                    )
                )

                Button {
                    onOpenNotes?()
                } label: {
                    Image(systemName: "note.text")
                        .foregroundColor(.primary)
                }
                .accessibilityLabel(
                    NSLocalizedString(
                        "quran_note_list_header_title",
                        comment: ""
                    )
                )

                Button {
                    onOpenSettings?()
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.primary)
                }
            }
        }
        .task {
            viewModel.loadIfNeeded()
        }
        .onAppear {
            viewModel.refreshLastRead()
        }
        // Beside a surah the list never reappears, so catch up when another
        // one opens.
        .onChange(of: openReading) {
            viewModel.refreshLastRead()
        }
    }

    private func isOpen(_ surah: SurahListResponse) -> Bool {
        guard case .surahDetail(let number, _, _) = openReading else { return false }
        return surah.number == number
    }

    private var quickSurahs: [SurahListResponse] {
        viewModel.surahs.quickAccessSurahs(quickAccessSurahNumbers)
    }

    private var quickAccess: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(
                    NSLocalizedString(
                        "surah_list_quick_access_title",
                        comment: ""
                    )
                )
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.title)

                Spacer()
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(quickSurahs, id: \.number) { surah in
                        Button {
                            onSelect?(surah)
                        } label: {
                            QuickAccessSurahCard(surah: surah)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
            .defaultScrollAnchor(.leading)
        }
    }

    private var listHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(NSLocalizedString("surah_list_all_title", comment: ""))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.title)

            Spacer()

            Text(
                String(
                    format: NSLocalizedString(
                        "surah_list_count_format",
                        comment: ""
                    ),
                    viewModel.surahs.count
                )
            )
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.textGray)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var loadingState: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<10, id: \.self) { _ in
                    ListRowPlaceholder()
                        .background(Color.backgroundGray)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                }
            }
            .padding(.top, 8)
        }
        .background(.appBackground)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label {
                Text(
                    NSLocalizedString(
                        "surah_list_empty_list_title",
                        comment: ""
                    )
                )
            } icon: {
                IllustrationImage(name: Illustration.quranClosed, size: Illustration.emptyStateSize)
            }
        } description: {
            Text(
                NSLocalizedString(
                    "surah_list_empty_list_subtitle",
                    comment: ""
                )
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.appBackground)
    }
}

extension SurahListResponse {
    /// "Makkiyah • 7 verses"
    var originAndVerses: String {
        let origin = revelationType?.lowercased() == "meccan"
            ? NSLocalizedString("quran_revelation_makkan", comment: "")
            : NSLocalizedString("quran_revelation_madani", comment: "")

        return String(
            format: NSLocalizedString("surah_list_subtitle", comment: ""),
            origin,
            String(numberOfAyahs ?? 0)
        )
    }
}
