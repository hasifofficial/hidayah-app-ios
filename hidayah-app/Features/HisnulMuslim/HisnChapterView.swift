//
//  HisnChapterView.swift
//  hidayah-app
//

import SwiftUI

/// One Hisnul Muslim chapter: its du'as laid out like ayahs in the Quran
/// reader, each with its narration reference.
struct HisnChapterView: View {
    let viewModel: HisnulMuslimViewModel
    let chapterID: Int
    let onOpenSettings: () -> Void

    @State private var showingReadingSettings = false

    @AppStorage(
        Storage.StorageKey.hisnArabicFontSize.rawValue,
        store: Storage.userDefaults
    ) private var arabicFontSize = 22.0

    @AppStorage(
        Storage.StorageKey.hisnShowTranslation.rawValue,
        store: Storage.userDefaults
    ) private var showTranslation = true

    var body: some View {
        Group {
            if viewModel.loadError != nil {
                HisnErrorState { viewModel.retry() }
            } else if let chapter = viewModel.chapter(id: chapterID) {
                content(for: chapter)
            } else if viewModel.isLoaded {
                ContentUnavailableView(
                    NSLocalizedString("hisn_chapter_missing", comment: ""),
                    systemImage: "book.closed"
                )
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.appBackground)
        .navigationTitle(
            String(
                format: NSLocalizedString("hisn_chapter_number_format", comment: ""),
                chapterID
            )
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showingReadingSettings = true
                } label: {
                    Image(systemName: "textformat.size")
                        .foregroundColor(.primary)
                }
                .accessibilityLabel(
                    NSLocalizedString("quran_reading_settings_title", comment: "")
                )

                Button(action: onOpenSettings) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.primary)
                }
            }
        }
        .onAppear {
            viewModel.loadIfNeeded()
        }
        .sheet(isPresented: $showingReadingSettings) {
            ReadingSettingsView(book: .hisn)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func content(for chapter: HisnChapter) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ReaderHeaderCard(
                        icon: AppFeature.hisn.icon,
                        illustration: AppFeature.hisn.illustration,
                        label: String(
                            format: NSLocalizedString("hisn_chapter_label_format", comment: ""),
                            chapter.id
                        ),
                        title: chapter.title
                    ) {
                        if !chapter.arabicTitle.isEmpty {
                            Text(chapter.arabicTitle)
                                .font(.kitabBold(size: 20))
                                .foregroundColor(.lightGreen)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        HisnLanguageButton(viewModel: viewModel)
                    }
                    .loadAnimation(offset: 16)

                    ForEach(Array(chapter.duas.enumerated()), id: \.element.id) { index, dua in
                        HisnDuaRow(
                            dua: dua,
                            number: index + 1,
                            arabicFontSize: arabicFontSize,
                            showTranslation: showTranslation,
                            shareText: viewModel.shareText(for: dua, in: chapter),
                            isBookmarked: viewModel.isBookmarked(dua),
                            onToggleBookmark: { viewModel.toggleBookmark(dua, in: chapter) }
                        )
                        .id(dua.id)
                        .loadAnimation(
                            delay: min(Double(index) * 0.02, 0.3),
                            offset: 12
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 100)
            }
            // Again when another bookmark in the open chapter is tapped in
            // the list beside it.
            .task(id: viewModel.focusedDuaID) {
                scrollToFocusedDua(in: chapter, with: proxy)
            }
        }
    }

    /// Opens at the du'a whose bookmark was tapped, once.
    private func scrollToFocusedDua(in chapter: HisnChapter, with proxy: ScrollViewProxy) {
        guard let id = viewModel.focusedDuaID else { return }
        viewModel.focusedDuaID = nil
        guard chapter.duas.contains(where: { $0.id == id }) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            withAnimation(.easeInOut(duration: 0.3)) {
                proxy.scrollTo(id, anchor: .top)
            }
        }
    }
}
