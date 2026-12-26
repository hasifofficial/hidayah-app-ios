//
//  HisnulMuslimView.swift
//  hidayah-app
//

import SwiftUI

/// The Hisnul Muslim chapters, searchable by title or du'a translation.
struct HisnulMuslimView: View {
    @Bindable var viewModel: HisnulMuslimViewModel
    let onSelect: (HisnChapter) -> Void
    var onOpenBookmarks: () -> Void = {}
    let onOpenSettings: () -> Void

    @Environment(\.openReading) private var openReading

    var body: some View {
        Group {
            if viewModel.loadError != nil {
                HisnErrorState { viewModel.retry() }
            } else if !viewModel.isLoaded {
                placeholder
            } else if viewModel.filteredChapters.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                list
            }
        }
        .background(.appBackground)
        .searchable(
            text: $viewModel.searchText,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: Text(NSLocalizedString("hisn_search_prompt", comment: ""))
        )
        .navigationTitle(NSLocalizedString("hisn_header_title", comment: ""))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(action: onOpenBookmarks) {
                    Image(systemName: "bookmark")
                        .foregroundColor(.primary)
                }
                .accessibilityLabel(
                    NSLocalizedString("hisn_bookmark_list_header_title", comment: "")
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
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if viewModel.searchText.isEmpty {
                    ReaderHeaderCard(
                        icon: AppFeature.hisn.icon,
                        illustration: AppFeature.hisn.illustration,
                        label: NSLocalizedString("hisn_header_label", comment: ""),
                        title: NSLocalizedString("hisn_header_title", comment: "")
                    ) {
                        Text(NSLocalizedString("hisn_about", comment: ""))
                            .font(.system(size: 13))
                            .foregroundColor(.textGray)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)

                        HisnLanguageButton(viewModel: viewModel)
                    }
                    .padding(.bottom, 12)
                    .loadAnimation(offset: 12)
                }

                ForEach(
                    Array(viewModel.filteredChapters.enumerated()),
                    id: \.element.id
                ) { index, chapter in
                    Button {
                        onSelect(chapter)
                    } label: {
                        HisnChapterRow(chapter: chapter)
                            .openRow(openReading == .hisnChapter(id: chapter.id))
                    }
                    .buttonStyle(.plain)
                    .loadAnimation(
                        delay: min(Double(index) * 0.025, 0.3),
                        offset: 10
                    )
                }
            }
            .padding(.bottom, 100)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private var placeholder: some View {
        VStack(spacing: 12) {
            ForEach(0..<6, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.backgroundGray)
                    .frame(height: 72)
            }
            Spacer()
        }
        .padding(16)
    }
}

/// Shown when the bundled Hisnul Muslim can't be read.
struct HisnErrorState: View {
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(.lightGreen)

            Text(NSLocalizedString("hisn_load_error", comment: ""))
                .font(.system(size: 15))
                .foregroundColor(.title)
                .multilineTextAlignment(.center)

            Button(NSLocalizedString("hisn_retry", comment: ""), action: onRetry)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.lightGreen)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 24)
    }
}
