//
//  HisnDuaRow.swift
//  hidayah-app
//

import SwiftUI

/// One du'a of a Hisnul Muslim chapter: the Arabic, its translation and the
/// narration it comes from.
struct HisnDuaRow: View {
    let dua: HisnDua
    /// The du'a's position in its chapter, starting at 1.
    let number: Int
    let arabicFontSize: Double
    let showTranslation: Bool
    let shareText: String
    let isBookmarked: Bool
    let onToggleBookmark: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                NumberSealBadge(number: number)

                Spacer(minLength: 8)

                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.lightGreen)
                        .frame(width: 40, height: 40)
                        .background(Color.backgroundGray)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    String(
                        format: NSLocalizedString("hisn_share_accessibility", comment: ""),
                        number
                    )
                )

                ReaderCircleButton(
                    icon: isBookmarked ? "bookmark.fill" : "bookmark",
                    isActive: isBookmarked,
                    accessibilityLabel: String(
                        format: NSLocalizedString(
                            isBookmarked ? "hisn_remove_bookmark_accessibility" : "hisn_bookmark_accessibility",
                            comment: ""
                        ),
                        number
                    ),
                    action: onToggleBookmark
                )
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            ReaderTextBlock(
                arabic: dua.arabic,
                translation: showTranslation ? dua.translation : nil,
                arabicFontSize: arabicFontSize,
                numberFont: Font.uthmanicDouri(size:)
            )

            if !dua.reference.isEmpty {
                Text(dua.reference)
                    .font(.system(size: 12))
                    .foregroundColor(.textGray)
                    .lineSpacing(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .accessibilityLabel(
                        String(
                            format: NSLocalizedString("hisn_reference_accessibility", comment: ""),
                            dua.reference
                        )
                    )
            }

            ReaderRowDivider()
        }
        .padding(.top, 8)
    }
}
