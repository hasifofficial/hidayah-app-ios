//
//  HisnBookmarkCard.swift
//  hidayah-app
//

import SwiftUI

/// A compact card for a bookmarked du'a in Home's bookmark row, the same
/// size and look as the surah bookmark cards beside it.
struct HisnBookmarkCard: View {
    let item: HisnBookmarkedDua

    private var detail: String {
        String(
            format: NSLocalizedString("hisn_bookmark_card_detail", comment: ""),
            item.number
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                ZStack {
                    Circle()
                        .fill(Color.lightGreen.opacity(0.14))

                    Text("\(item.chapter.id)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.lightGreen)
                }
                .frame(width: 28, height: 28)

                Spacer()

                IllustrationImage(name: Illustration.bookmark, size: 28)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.chapter.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(detail)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textGray)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Text(item.chapter.arabicTitle)
                .font(.kitabBold(size: 20))
                .foregroundColor(.lightGreen)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(width: 142, alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.lightGreen.opacity(0.14),
                            Color.backgroundGray
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.lightGreen.opacity(0.14), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            [item.chapter.title, detail, item.chapter.arabicTitle].joined(separator: ", ")
        )
    }
}
