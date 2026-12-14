//
//  HisnBookmarkListView.swift
//  hidayah-app
//

import SwiftUI

/// The bookmarked Hisnul Muslim du'as, newest first, opened from the
/// bookmark button on the chapter list like the Quran's bookmark list.
struct HisnBookmarkListView: View {
    let viewModel: HisnulMuslimViewModel
    /// Opens the du'a's chapter. `focusedDuaID` is already set, so the
    /// chapter scrolls to the du'a.
    let onSelect: (HisnChapter) -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        Group {
            if viewModel.loadError != nil {
                HisnErrorState { viewModel.retry() }
            } else if !viewModel.isLoaded {
                placeholder
            } else if viewModel.bookmarkedDuas.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .background(.appBackground)
        .navigationTitle(NSLocalizedString("hisn_bookmark_list_header_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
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
        let bookmarks = viewModel.bookmarkedDuas
        return ScrollView {
            LazyVStack(spacing: 0) {
                summary(count: bookmarks.count)
                    .loadAnimation()
                    .padding(.bottom, 6)

                ForEach(Array(bookmarks.enumerated()), id: \.element.id) { index, item in
                    Button {
                        viewModel.focusedDuaID = item.dua.id
                        onSelect(item.chapter)
                    } label: {
                        HisnBookmarkRow(item: item)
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
    }

    private func summary(count: Int) -> some View {
        HStack(spacing: 12) {
            IllustrationImage(name: Illustration.bookmark, size: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(NSLocalizedString("hisn_bookmark_list_saved_title", comment: ""))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.title)

                Text(countText(count))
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

    private func countText(_ count: Int) -> String {
        count == 1
            ? NSLocalizedString("hisn_bookmark_list_count_one", comment: "")
            : String(
                format: NSLocalizedString("hisn_bookmark_list_count_format", comment: ""),
                count
            )
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label {
                Text(NSLocalizedString("hisn_bookmark_list_empty_title", comment: ""))
            } icon: {
                IllustrationImage(name: Illustration.bookmark, size: Illustration.emptyStateSize)
            }
        } description: {
            Text(NSLocalizedString("hisn_bookmark_list_empty_subtitle", comment: ""))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
