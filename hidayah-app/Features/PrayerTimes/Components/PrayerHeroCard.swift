//
//  PrayerHeroCard.swift
//  hidayah-app
//

import SwiftUI

/// The next prayer, large, over its own sky.
struct PrayerHeroCard: View {
    let schedule: PrayerSchedule
    let next: PrayerMoment

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(NSLocalizedString("prayer_next_label", comment: ""))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))

                    Text(next.prayer.displayName)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(.white)
                        .contentTransition(.opacity)
                        .animation(.prayerSceneChange, value: next.prayer)

                    Text(schedule.timeText(next.date))
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.white)
                        .contentTransition(.opacity)
                        .animation(.prayerSceneChange, value: next.prayer)

                    PrayerCountdownText(date: next.date)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.18), in: Capsule())
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                PrayerIllustration(prayer: next.prayer, size: 128, sweepsFromFajr: true)
            }

            // Across the card, since a zone can name many districts.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "location.fill")
                    .font(.system(size: 11))
                    .accessibilityHidden(true)

                Text(schedule.locationName)
                    .font(.system(size: 12, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundColor(.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        // The day plays from Fajr up to the next prayer as the screen opens.
        .background(PrayerSceneBackground(prayer: next.prayer, sweepsFromFajr: true))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
