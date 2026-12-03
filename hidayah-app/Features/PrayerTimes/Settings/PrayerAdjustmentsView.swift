//
//  PrayerAdjustmentsView.swift
//  hidayah-app
//

import SwiftUI

/// Minutes added to or taken off each time, to match a local mosque.
struct PrayerAdjustmentsView: View {
    let viewModel: PrayerSettingsViewModel

    var body: some View {
        List {
            PrayerSettingsNote(text: NSLocalizedString("prayer_setting_adjust_note", comment: ""))

            ForEach(viewModel.visiblePrayers) { prayer in
                row(prayer)
            }

            if viewModel.hasAdjustments {
                Button(action: viewModel.resetAdjustments) {
                    Text(NSLocalizedString("prayer_setting_adjust_reset", comment: ""))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .settingsListRow()
            }
        }
        .prayerSettingsList()
        .navigationTitle(NSLocalizedString("prayer_setting_adjust_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ prayer: Prayer) -> some View {
        let minutes = viewModel.adjustment(for: prayer)

        return HStack(spacing: 12) {
            IllustrationImage(name: prayer.illustration, size: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(prayer.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)

                if let time = viewModel.todayTime(prayer) {
                    Text(time)
                        .font(.system(size: 12))
                        .monospacedDigit()
                        .foregroundColor(.textGray)
                }
            }

            Spacer(minLength: 8)

            Text(PrayerTimesFormatter.adjustment(minutes))
                .font(.system(size: 13, weight: .semibold))
                .monospacedDigit()
                .foregroundColor(minutes == 0 ? .textGray : .lightGreen)

            Stepper(
                prayer.displayName,
                value: Binding(
                    get: { minutes },
                    set: { viewModel.setAdjustment($0, for: prayer) }
                ),
                in: PrayerSettings.adjustmentRange
            )
            .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .settingsListRow()
    }
}
