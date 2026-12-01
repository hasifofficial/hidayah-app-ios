//
//  WatchPrayerView.swift
//  hidayah-app-watch
//

import SwiftUI

/// The next prayer, then the day's times. The iPhone sends several days at
/// a time, so this works away from it.
struct WatchPrayerView: View {
    let state: WatchPrayerState?

    var body: some View {
        TimelineView(.everyMinute) { context in
            if let schedule = state?.schedule,
               let next = schedule.next(after: context.date),
               let day = schedule.day(at: context.date) {
                times(schedule, next: next, day: day, now: context.date)
            } else {
                message
            }
        }
        .navigationTitle(String(localized: "watch_prayer_title"))
    }

    private func times(
        _ schedule: PrayerSchedule,
        next: PrayerMoment,
        day: PrayerDay,
        now: Date
    ) -> some View {
        let current = schedule.current(at: now)

        return List {
            Section {
                hero(schedule, next: next, now: now)
                    .listRowBackground(
                        PrayerSky(prayer: next.prayer)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    )
            }

            Section {
                ForEach(schedule.visiblePrayers) { prayer in
                    row(
                        prayer,
                        time: schedule.timeText(day.time(prayer)),
                        isCurrent: current == PrayerMoment(prayer: prayer, date: day.time(prayer))
                    )
                }
            } footer: {
                Text(schedule.locationName)
            }
        }
    }

    private func hero(_ schedule: PrayerSchedule, next: PrayerMoment, now: Date) -> some View {
        HStack(spacing: 8) {
            Image(next.prayer.illustration)
                .resizable()
                .scaledToFit()
                .frame(width: 58, height: 58)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(next.prayer.displayName)
                    .font(.headline)
                Text(schedule.timeText(next.date))
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                Text(PrayerCountdown.text(from: now, to: next.date))
                    .font(.caption2)
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private func row(_ prayer: Prayer, time: String, isCurrent: Bool) -> some View {
        HStack(spacing: 8) {
            Image(prayer.illustration)
                .resizable()
                .scaledToFit()
                .frame(width: 26, height: 26)
                .accessibilityHidden(true)

            Text(prayer.displayName)
                .font(.footnote.weight(isCurrent ? .bold : .regular))

            Spacer(minLength: 4)

            Text(time)
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .monospacedDigit()
        }
        .foregroundStyle(isCurrent ? Color.lightGreen : .primary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var message: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image("IllustrationPrayer")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                Text(
                    String(
                        localized: state?.schedule == nil
                            ? "watch_prayer_setup_message"
                            : "watch_prayer_stale_message"
                    )
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding()
        }
    }
}
