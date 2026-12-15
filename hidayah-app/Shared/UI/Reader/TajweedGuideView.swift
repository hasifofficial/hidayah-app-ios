//
//  TajweedGuideView.swift
//  hidayah-app
//

import SwiftUI

/// What each tajweed colour means, opened from the Quran reader.
struct TajweedGuideView: View {
    @Environment(\.dismiss) private var dismiss

    /// Heavy letters are coloured in the Mushaf only.
    var includesHeavyLetters = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(NSLocalizedString("tajweed_guide_intro", comment: ""))
                        .font(.system(size: 13))
                        .foregroundColor(.textGray)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 0) {
                        ForEach(
                            Array(
                                TajweedLegendItem
                                    .items(includingHeavyLetters: includesHeavyLetters)
                                    .enumerated()
                            ),
                            id: \.element
                        ) { index, item in
                            if index > 0 {
                                Divider()
                                    .overlay(Color.textGray.opacity(0.08))
                                    .padding(.leading, 40)
                            }

                            row(item)
                        }
                    }
                    .background(Color.backgroundGray)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(16)
            }
            .background(.appBackground)
            .navigationTitle(NSLocalizedString("tajweed_guide_title", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(NSLocalizedString("quran_reading_done", comment: "")) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.lightGreen)
                }
            }
        }
    }

    private func row(_ item: TajweedLegendItem) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(item.color)
                .frame(width: 14, height: 14)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(NSLocalizedString(item.titleKey, comment: ""))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(item.color)

                Text(NSLocalizedString(item.descriptionKey, comment: ""))
                    .font(.system(size: 13))
                    .foregroundColor(.title)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
