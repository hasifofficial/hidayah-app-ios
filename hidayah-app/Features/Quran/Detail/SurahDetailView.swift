//
//  SurahDetailView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct SurahDetailView: View {
    let viewModel: SurahDetailViewModel

    @State private var activeSelection: DetailSelection?
    @State private var showingReadingSettings = false
    @State private var showingTajweedGuide = false
    @State private var noteTarget: QuranNoteTarget?

    @AppStorage(
        Storage.StorageKey.quranArabicFontSize.rawValue,
        store: Storage.userDefaults
    ) private var arabicFontSize = 22.0

    @AppStorage(
        Storage.StorageKey.quranShowTranslation.rawValue,
        store: Storage.userDefaults
    ) private var showTranslation = true

    @AppStorage(
        Storage.StorageKey.quranShowNotes.rawValue,
        store: Storage.userDefaults
    ) private var showNotes = true

    @AppStorage(
        Storage.StorageKey.quranShowTajweed.rawValue,
        store: Storage.userDefaults
    ) private var showTajweed = Storage.showsTajweedByDefault

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if viewModel.isLoading && viewModel.ayahs.isEmpty {
                        placeholder
                    } else {
                        detailCard
                            .loadAnimation(offset: 16)

                        ForEach(
                            Array(viewModel.ayahs.enumerated()),
                            id: \.element.id
                        ) { index, ayah in
                            ayahView(ayah)
                                .id(ayah.numberInSurah)
                                .loadAnimation(
                                    delay: min(
                                        Double(index) * 0.02,
                                        0.3
                                    ),
                                    offset: 12
                                )
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(
                id: Binding(
                    get: { viewModel.topVisibleAyah },
                    set: { viewModel.topVisibleAyah = $0 }
                ),
                anchor: .top
            )
            .background(.appBackground)
            .onChange(of: viewModel.scrollToAyah) { _, ayah in
                guard let ayah else { return }

                DispatchQueue.main.async {
                    withAnimation {
                        proxy.scrollTo(ayah, anchor: .top)
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadIfNeeded()
            viewModel.refreshNotes()
        }
        .onChange(of: showTajweed) { _, isOn in
            viewModel.showTajweedChanged(isOn)
        }
        .navigationDestination(item: $noteTarget) { target in
            QuranNoteEditorView(
                target: target,
                onSave: { text in
                    guard let ayah = ayah(for: target) else { return }
                    viewModel.saveNote(text, for: ayah)
                },
                onDelete: {
                    guard let ayah = ayah(for: target) else { return }
                    viewModel.deleteNote(for: ayah)
                }
            )
        }
        .sheet(item: $activeSelection) { selection in
            SelectionView(
                title: selection.title,
                items: selection == .recitation
                    ? viewModel.recitationItems
                    : viewModel.translationItems,
                selectedValue: selection == .recitation
                    ? viewModel.selectedRecitationValue
                    : viewModel.selectedTranslationValue,
                onSelect: { item in
                    switch selection {
                    case .recitation:
                        viewModel.selectRecitation(item)
                    case .translation:
                        viewModel.selectTranslation(item)
                    }
                }
            )
        }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Only while the colours are on, so the key is one tap away
            // while reading.
            if showTajweed {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingTajweedGuide = true
                    } label: {
                        Image(systemName: "info.circle")
                            .foregroundColor(.primary)
                    }
                    .accessibilityLabel(
                        NSLocalizedString("tajweed_guide_title", comment: "")
                    )
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingReadingSettings = true
                } label: {
                    Image(systemName: "textformat.size")
                        .foregroundColor(.primary)
                }
                .accessibilityLabel(
                    NSLocalizedString(
                        "quran_reading_settings_title",
                        comment: ""
                    )
                )
            }
        }
        .sheet(isPresented: $showingTajweedGuide) {
            TajweedGuideView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingReadingSettings) {
            ReadingSettingsView(showsReadingMode: true)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert(
            viewModel.errorMessage ?? "",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.errorMessage = nil
                    }
                }
            )
        ) {
            Button(NSLocalizedString("common_ok", comment: "")) {
                viewModel.errorMessage = nil
            }
        }
    }

    private var detailCard: some View {
        ReaderHeaderCard(
            icon: "book.closed.fill",
            illustration: AppFeature.quran.illustration,
            label: NSLocalizedString("surah_detail_heading", comment: ""),
            title: viewModel.surahName
        ) {
            Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                .font(.amiriRegular(size: 23))
                .foregroundColor(.lightGreen)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(viewModel.descriptionText)
                .font(.system(size: 13))
                .foregroundColor(.textGray)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                ReaderSelectionButton(
                    icon: "speaker.wave.2.bubble",
                    title: viewModel.reciterName
                ) {
                    activeSelection = .recitation
                }

                ReaderSelectionButton(
                    icon: "globe",
                    title: viewModel.translationName
                ) {
                    activeSelection = .translation
                }
            }
        }
    }

    private func ayahView(_ ayah: SurahDetailAyah) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                NumberSealBadge(number: ayah.numberInSurah)

                Spacer(minLength: 8)

                ShareLink(item: viewModel.shareText(for: ayah)) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.lightGreen)
                        .frame(width: 40, height: 40)
                        .background(Color.backgroundGray)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    NSLocalizedString("surah_detail_share_ayah", comment: "")
                )

                ReaderCircleButton(
                    icon: viewModel.playingAyahID == ayah.id
                        ? "pause.fill"
                        : "play.fill",
                    isActive: viewModel.playingAyahID == ayah.id,
                    accessibilityLabel: NSLocalizedString(
                        viewModel.playingAyahID == ayah.id
                            ? "surah_detail_pause_ayah"
                            : "surah_detail_play_ayah",
                        comment: ""
                    )
                ) {
                    viewModel.toggleAudio(ayah: ayah)
                }

                ReaderCircleButton(
                    icon: viewModel.bookmarkedAyahs.contains(
                        ayah.numberInSurah
                    )
                        ? "bookmark.fill"
                        : "bookmark",
                    isActive: viewModel.bookmarkedAyahs.contains(
                        ayah.numberInSurah
                    ),
                    accessibilityLabel: NSLocalizedString(
                        viewModel.bookmarkedAyahs.contains(
                            ayah.numberInSurah
                        )
                            ? "surah_detail_remove_bookmark_ayah"
                            : "surah_detail_bookmark_ayah",
                        comment: ""
                    )
                ) {
                    viewModel.toggleBookmark(ayah: ayah)
                }

                ReaderCircleButton(
                    icon: viewModel.note(for: ayah) == nil
                        ? "note.text.badge.plus"
                        : "note.text",
                    isActive: viewModel.note(for: ayah) != nil,
                    accessibilityLabel: NSLocalizedString(
                        viewModel.note(for: ayah) == nil
                            ? "surah_detail_add_note_ayah"
                            : "surah_detail_edit_note_ayah",
                        comment: ""
                    )
                ) {
                    openNote(for: ayah)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            ReaderTextBlock(
                arabic: ayah.arabic,
                translation: showTranslation ? ayah.translation : nil,
                translationIsRTL: ayah.translationIsRTL,
                arabicFontSize: arabicFontSize,
                tajweed: showTajweed ? ayah.tajweed : nil
            )

            if showNotes, let note = viewModel.note(for: ayah) {
                noteCard(note, ayah: ayah)
            }

            ReaderRowDivider()
        }
        .padding(.top, 8)
    }

    /// The reader's note under the ayah it belongs to. Tapping edits it.
    private func noteCard(_ note: QuranNote, ayah: SurahDetailAyah) -> some View {
        Button {
            openNote(for: ayah)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "note.text")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.lightGreen)
                    .padding(.top, 2)

                Text(note.text)
                    .font(.system(size: 14))
                    .foregroundColor(.title)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.lightGreen.opacity(0.10))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .accessibilityLabel(
            String(
                format: NSLocalizedString("surah_detail_note_accessibility", comment: ""),
                note.text
            )
        )
        .accessibilityHint(NSLocalizedString("surah_detail_edit_note_ayah", comment: ""))
    }

    private func openNote(for ayah: SurahDetailAyah) {
        guard let surahNumber = viewModel.selectedSurahNo else { return }

        noteTarget = QuranNoteTarget(
            surahNumber: surahNumber,
            numberInSurah: ayah.numberInSurah,
            surahName: viewModel.surahName,
            arabic: ayah.arabic,
            existingText: viewModel.note(for: ayah)?.text
        )
    }

    private func ayah(for target: QuranNoteTarget) -> SurahDetailAyah? {
        viewModel.ayahs.first { $0.numberInSurah == target.numberInSurah }
    }

    private var placeholder: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 16)
                .fill(.lightGreen.opacity(0.25))
                .frame(height: 220)

            ForEach(0..<3, id: \.self) { _ in
                VStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.backgroundGray)
                        .frame(height: 46)

                    ShimmerBar()
                        .frame(height: 16)

                    ShimmerBar()
                        .frame(width: 200, height: 12)
                }
            }
        }
        .padding(16)
    }
}

private enum DetailSelection: String, Identifiable {
    case recitation
    case translation

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recitation:
            return NSLocalizedString(
                "surah_recitation_drawer_title",
                comment: ""
            )
        case .translation:
            return NSLocalizedString(
                "surah_translation_drawer_title",
                comment: ""
            )
        }
    }
}

/// Every way into a surah lands here; it shows the ayah list or the Mushaf
/// pages, following the reading mode.
struct SurahDetailScreen: View {
    @State private var viewModel: SurahDetailViewModel
    @State private var mushafViewModel: MushafViewModel

    @AppStorage(
        Storage.StorageKey.quranReadingMode.rawValue,
        store: Storage.userDefaults
    ) private var readingMode = QuranReadingMode.list

    init(
        surahService: SurahService,
        surahNumber: Int,
        title: String?,
        bookmarkedAyah: Int?,
        mushafLoader: MushafLoading = BundleMushafLoader()
    ) {
        let viewModel = SurahDetailViewModel(
            surahService: surahService,
            bookmarkedAyah: bookmarkedAyah,
            scrollToSpecificAyah: bookmarkedAyah != nil
        )
        viewModel.selectedSurahNo = surahNumber
        viewModel.title = title ?? ""
        _viewModel = State(initialValue: viewModel)
        _mushafViewModel = State(
            initialValue: MushafViewModel(
                surahNumber: surahNumber,
                ayahNumber: bookmarkedAyah,
                loader: mushafLoader,
                recitation: SurahRecitationSource(service: surahService)
            )
        )
    }

    var body: some View {
        switch readingMode {
        case .list:
            SurahDetailView(viewModel: viewModel)
        case .mushaf:
            MushafView(viewModel: mushafViewModel)
        }
    }
}
