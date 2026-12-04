//
//  HomePrayerCard.swift
//  hidayah-app
//

import SwiftUI

/// The next prayer and today's five times, on Home above the tracker card.
/// Until a place is set up it offers to.
struct HomePrayerCard: View {
    /// Nil while there is nothing to show.
    let schedule: PrayerSchedule?
    let hasPlace: Bool
    let isRefreshing: Bool
    let onOpen: () -> Void

    var body: some View {
        TimelineView(.everyMinute) { context in
            Button(action: onOpen) {
                if let schedule,
                   let day = schedule.day(at: context.date),
                   let next = schedule.next(after: context.date) {
                    times(schedule, day: day, next: next)
                } else {
                    prompt
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Times

    private func times(
        _ schedule: PrayerSchedule,
        day: PrayerDay,
        next: PrayerMoment
    ) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                PrayerIllustration(prayer: next.prayer, size: 64)

                VStack(alignment: .leading, spacing: 3) {
                    Text(NSLocalizedString("prayer_next_label", comment: ""))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))

                    Text("\(next.prayer.displayName) · \(schedule.timeText(next.date))")
                        .font(.system(size: 19, weight: .bold))
                        .monospacedDigit()
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        // Only shrinks to fit the width, not the height.
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                        .animation(.prayerSceneChange, value: next.prayer)

                    PrayerCountdownText(date: next.date)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(schedule.locationName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Takes exactly the room between the illustration and the
                // arrow, so long names can't push the card wider.
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
            }

            HStack(spacing: 4) {
                ForEach(Prayer.obligatory) { prayer in
                    column(prayer, day: day, schedule: schedule, next: next)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PrayerSceneBackground(prayer: next.prayer, trailingShade: 0.4))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(Rectangle())
    }

    private func column(
        _ prayer: Prayer,
        day: PrayerDay,
        schedule: PrayerSchedule,
        next: PrayerMoment
    ) -> some View {
        // After Isha the next Fajr is tomorrow's, so none of today's is.
        let isNext = next == PrayerMoment(prayer: prayer, date: day.time(prayer))

        return VStack(spacing: 4) {
            Text(prayer.displayName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(isNext ? 1 : 0.8))

            PrayerSceneArt(prayer: prayer)
                .frame(width: 30, height: 30)

            Text(schedule.compactTimeText(day.time(prayer)))
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.white)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            .white.opacity(isNext ? 0.22 : 0.08),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        // The highlight moves on with the scene.
        .animation(.prayerSceneChange, value: isNext)
    }

    // MARK: - No times

    private var promptText: String {
        if !hasPlace {
            return NSLocalizedString("home_prayer_setup", comment: "")
        }
        return NSLocalizedString(
            isRefreshing ? "home_prayer_loading" : "home_prayer_unavailable",
            comment: ""
        )
    }

    private var prompt: some View {
        HStack(spacing: 14) {
            IllustrationImage(name: AppFeature.prayer.illustration, size: 58)

            VStack(alignment: .leading, spacing: 4) {
                Text(NSLocalizedString("prayer_header_title", comment: ""))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.title)

                Text(promptText)
                    .font(.system(size: 13))
                    .foregroundColor(.title.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.textGray)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.backgroundGray)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.lightGreen.opacity(0.08), lineWidth: 1)
        }
        .contentShape(Rectangle())
    }
}
