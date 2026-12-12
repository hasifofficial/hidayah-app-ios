//
//  HisnChapterRow.swift
//  hidayah-app
//

import SwiftUI

/// A chapter in the Hisnul Muslim list: its number, title, Arabic title and
/// how many du'as it holds. Titles can be long, so they wrap.
struct HisnChapterRow: View {
    let chapter: HisnChapter

    private var duaCount: String {
        chapter.duas.count == 1
            ? NSLocalizedString("hisn_dua_count_one", comment: "")
            : String(
                format: NSLocalizedString("hisn_dua_count_format", comment: ""),
                chapter.duas.count
            )
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.lightGreen.opacity(0.12))

                Text("\(chapter.id)")
                    .font(.system(size: 13, weight: .bold))
                    .monospacedDigit()
                    .foregroundColor(.lightGreen)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(chapter.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.title)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(duaCount)
                .font(.system(size: 12))
                .foregroundColor(.textGray)

                if !chapter.arabicTitle.isEmpty {
                    Text(chapter.arabicTitle)
                        .font(.kitabBold(size: 17))
                        .foregroundColor(.lightGreen)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
