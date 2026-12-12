//
//  HisnBookmarkRow.swift
//  hidayah-app
//

import SwiftUI

/// A bookmarked du'a in the Hisnul Muslim list: its chapter, its number in
/// the chapter and the start of its translation.
struct HisnBookmarkRow: View {
    let item: HisnBookmarkedDua

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.lightGreen.opacity(0.12))

                Image(systemName: "bookmark.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.lightGreen)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.chapter.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.title)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(
                    String(
                        format: NSLocalizedString("hisn_bookmark_subtitle_format", comment: ""),
                        item.chapter.id,
                        item.number
                    )
                )
                .font(.system(size: 12))
                .foregroundColor(.textGray)

                Text(item.dua.translation)
                    .font(.system(size: 13))
                    .foregroundColor(.textGray)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 0)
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
