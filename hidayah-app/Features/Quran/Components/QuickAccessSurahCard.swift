//
//  QuickAccessSurahCard.swift
//  hidayah-app
//

import SwiftUI

/// A compact surah card, shown in the Quick Access rows of the Quran list
/// and Home, and for bookmarks on Home (with the verse as `detail`).
struct QuickAccessSurahCard: View {
    let surah: SurahListResponse
    /// An extra line under the name, such as the bookmarked verse.
    var detail: String? = nil
    /// The illustration in the top corner: a mushaf, or a bookmark.
    var illustration = Illustration.quranClosed

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                ZStack {
                    Circle()
                        .fill(Color.lightGreen.opacity(0.14))

                    Text("\(surah.number ?? 0)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.lightGreen)
                }
                .frame(width: 28, height: 28)

                Spacer()

                IllustrationImage(name: illustration, size: 28)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(surah.englishName ?? "")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)
                    .lineLimit(1)

                if let detail {
                    Text(detail)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textGray)
                        .lineLimit(1)
                }
            }

            if let ligature = surah.number.flatMap(Font.surahNameLigature(for:)) {
                Text(ligature)
                    .font(.surahNameFont(size: 44))
                    .foregroundColor(.lightGreen)
                    .lineLimit(1)
            } else {
                Text(surah.name ?? "")
                    .font(.kitabBold(size: 20))
                    .foregroundColor(.lightGreen)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        }
        .frame(width: 142, alignment: .leading)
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
            [surah.englishName, detail, surah.name]
                .compactMap { $0 }
                .joined(separator: ", ")
        )
    }
}

/// Which surahs Quran Quick Access offers, set by the
/// `quranQuickAccessSurahs` feature flag.
enum QuickAccessSurahs {
    /// Used when the flag is missing or isn't a list of numbers.
    static let defaultNumbers = [18, 32, 36, 56, 67]

    /// The surah numbers in `value`, in order. Numbers outside 1...114,
    /// repeats and anything that isn't a whole number are skipped. An empty
    /// list stays empty, which hides Quick Access.
    static func numbers(from value: JSONValue?) -> [Int] {
        guard case .array(let items) = value else { return defaultNumbers }

        var numbers: [Int] = []
        for item in items {
            guard case .number(let raw) = item,
                  let number = Int(exactly: raw),
                  (1...114).contains(number),
                  !numbers.contains(number) else { continue }
            numbers.append(number)
        }
        return numbers
    }
}

extension EnvironmentValues {
    /// The surahs Quran Quick Access shows, in order, from the feature flags.
    @Entry var quickAccessSurahNumbers: [Int] = QuickAccessSurahs.defaultNumbers
}

extension Array where Element == SurahListResponse {
    /// The surahs from `numbers` found in this list, in that order.
    func quickAccessSurahs(_ numbers: [Int]) -> [SurahListResponse] {
        numbers.compactMap { number in
            first { $0.number == number }
        }
    }
}
