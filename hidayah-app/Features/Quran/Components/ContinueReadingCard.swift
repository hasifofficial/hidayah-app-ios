//
//  ContinueReadingCard.swift
//  hidayah-app
//

import SwiftUI

/// Where the reader last stopped, with a button back to it. Shown at the top
/// of the Quran list.
struct ContinueReadingCard: View {
    let lastRead: LastReadSurah
    let action: () -> Void

    private var detail: String {
        String(
            format: NSLocalizedString("quran_last_read_ayah_format", comment: ""),
            lastRead.position.numberInSurah,
            lastRead.surah.numberOfAyahs ?? lastRead.position.numberInSurah
        )
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                IllustrationImage(name: AppFeature.quran.illustration, size: 48)

                VStack(alignment: .leading, spacing: 3) {
                    Text(NSLocalizedString("quran_last_read_title", comment: ""))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.lightGreen)
                        .textCase(.uppercase)

                    Text(lastRead.surah.englishName ?? "")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.title)
                        .lineLimit(1)

                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundColor(.textGray)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    Text(NSLocalizedString("quran_last_read_continue", comment: ""))
                        .font(.system(size: 13, weight: .semibold))

                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(Color.lightGreen, in: Capsule())
            }
            .padding(14)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.lightGreen.opacity(0.18), Color.backgroundGray],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.lightGreen.opacity(0.18), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            [
                NSLocalizedString("quran_last_read_title", comment: ""),
                lastRead.surah.englishName ?? "",
                detail
            ].joined(separator: ", ")
        )
        .accessibilityHint(NSLocalizedString("quran_last_read_hint", comment: ""))
    }
}
