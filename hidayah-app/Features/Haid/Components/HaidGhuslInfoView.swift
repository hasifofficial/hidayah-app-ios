//
//  HaidGhuslInfoView.swift
//  hidayah-app
//
//  What ghusl is and how it is done, from the ghusl reminder's info button.
//

import SwiftUI

struct HaidGhuslInfoView: View {
    @Environment(\.dismiss) private var dismiss

    /// The usual way to do ghusl, in order.
    private let stepKeys = [
        "haid_ghusl_info_step_intention",
        "haid_ghusl_info_step_hands",
        "haid_ghusl_info_step_clean",
        "haid_ghusl_info_step_wudu",
        "haid_ghusl_info_step_head",
        "haid_ghusl_info_step_body",
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    IllustrationImage(name: Illustration.ghusl, size: 56)
                        .accessibilityHidden(true)

                    Text(NSLocalizedString("haid_ghusl_info_title", comment: ""))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.title)
                }

                Text(NSLocalizedString("haid_ghusl_info_intro", comment: ""))
                    .font(.system(size: 15))
                    .foregroundColor(.title)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 10) {
                    Text(NSLocalizedString("haid_ghusl_info_steps_title", comment: ""))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.title)
                        .padding(.horizontal, 4)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(stepKeys.enumerated()), id: \.offset) { index, key in
                            step(number: index + 1, text: NSLocalizedString(key, comment: ""))
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                HaidNoteCard(
                    icon: "info.circle",
                    text: NSLocalizedString("haid_ghusl_info_madhab_note", comment: "")
                )
            }
            .padding(20)
        }
        .background(.appBackground)
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.textGray)
                    .frame(width: 30, height: 30)
                    .background(Color.backgroundGray, in: Circle())
            }
            .accessibilityLabel(NSLocalizedString("haid_ghusl_info_close", comment: ""))
            .padding(16)
        }
    }

    private func step(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(HaidPalette.ghuslGreen, in: Circle())
                .accessibilityHidden(true)

            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.title)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .accessibilityElement(children: .combine)
    }
}
