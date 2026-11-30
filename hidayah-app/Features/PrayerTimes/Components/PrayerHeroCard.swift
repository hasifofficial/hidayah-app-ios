//
//  PrayerHeroCard.swift
//  hidayah-app
//

import SwiftUI

/// The next prayer, large, over its own sky.
struct PrayerHeroCard: View {
    let schedule: PrayerSchedule
    let next: PrayerMoment
    let now: Date

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(NSLocalizedString("prayer_next_label", comment: ""))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))

                Text(next.prayer.displayName)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(.white)

                Text(schedule.timeText(next.date))
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)

                Text(PrayerCountdown.text(from: now, to: next.date))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.18), in: Capsule())
                    .padding(.top, 2)

                Label(schedule.placeName, systemImage: "location.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(2)
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            IllustrationImage(name: next.prayer.illustration, size: 128)
        }
        .padding(20)
        .background(PrayerSky(prayer: next.prayer))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
