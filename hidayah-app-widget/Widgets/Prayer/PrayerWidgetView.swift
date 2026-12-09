//
//  PrayerWidgetView.swift
//  hidayah-app-widget
//

import SwiftUI
import WidgetKit

struct PrayerWidgetEntryView: View {
    let entry: PrayerEntry

    /// Opens Prayer Times when the widget is tapped.
    static let widgetURL = URL(string: "hidayahapp://inAppDeeplink/prayer")

    @Environment(\.widgetFamily) private var environmentFamily: WidgetFamily

    /// Overrides the environment's family; the widget leaves it nil.
    private let familyOverride: WidgetFamily?

    init(entry: PrayerEntry, family: WidgetFamily? = nil) {
        self.entry = entry
        self.familyOverride = family
    }

    var body: some View {
        content
            .widgetURL(Self.widgetURL)
            .containerBackground(for: .widget) {
                background
            }
    }

    @ViewBuilder
    private var background: some View {
        if let next = entry.next {
            PrayerSky(prayer: next.prayer)
        } else {
            Color(.systemBackground)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch familyOverride ?? environmentFamily {
        case .accessoryInline:
            PrayerWidgetInlineView(entry: entry)
        case .accessoryCircular:
            PrayerWidgetCircularView(entry: entry)
        case .accessoryRectangular:
            PrayerWidgetRectangularView(entry: entry)
        case .systemMedium:
            if entry.next != nil, entry.day != nil {
                PrayerWidgetMediumView(entry: entry)
            } else {
                PrayerWidgetEmptyView(entry: entry)
            }
        default:
            if entry.next != nil {
                PrayerWidgetSmallView(entry: entry)
            } else {
                PrayerWidgetEmptyView(entry: entry)
            }
        }
    }
}

/// The logo in white, since its green and gold don't stand out on every sky.
private struct PrayerWidgetLogo: View {
    var body: some View {
        Image("hidayah_logo")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundColor(.white)
            .frame(width: 60, height: 30)
            // The image has clear space around the logo; line its edges up
            // with the widget's other contents.
            .padding(.horizontal, -5)
            .accessibilityLabel("Hidayah")
    }
}

private struct PrayerWidgetScene: View {
    let prayer: Prayer
    let size: CGFloat

    var body: some View {
        Image(prayer.illustration)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// "2:45:10", ticking down. Only the system's timer text ticks in a widget, so
/// hours aren't padded as they are in the app.
struct PrayerWidgetCountdown: View {
    let now: Date
    let date: Date

    var body: some View {
        Text(timerInterval: min(now, date)...date, countsDown: true)
            .monospacedDigit()
            .multilineTextAlignment(.leading)
    }
}

/// The logo and the next prayer's scene, then its name, time and how long is
/// left.
struct PrayerWidgetSmallView: View {
    let entry: PrayerEntry

    var body: some View {
        if let schedule = entry.schedule, let next = entry.next {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top, spacing: 0) {
                    PrayerWidgetLogo()
                    Spacer(minLength: 0)
                    PrayerWidgetScene(prayer: next.prayer, size: 46)
                }

                Spacer(minLength: 0)

                Text(next.prayer.displayName)
                    .font(.system(size: 20, weight: .bold))

                Text(schedule.timeText(next.date))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()

                PrayerWidgetCountdown(now: entry.date, date: next.date)
                    .font(.system(size: 11))
                    .opacity(0.85)
                    .minimumScaleFactor(0.8)

                HStack(spacing: 3) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 8))
                        .accessibilityHidden(true)
                    Text(schedule.locationName)
                        .font(.system(size: 10, weight: .medium))
                }
                .opacity(0.85)
            }
            .foregroundColor(.white)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

/// The next prayer over the day's five in a row, like Home's card.
struct PrayerWidgetMediumView: View {
    let entry: PrayerEntry

    var body: some View {
        if let schedule = entry.schedule, let next = entry.next, let day = entry.day {
            VStack(spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    PrayerWidgetScene(prayer: next.prayer, size: 48)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(next.prayer.displayName) · \(schedule.timeText(next.date))")
                            .font(.system(size: 17, weight: .bold))
                            .monospacedDigit()
                            .minimumScaleFactor(0.7)

                        // A timer asks for all the width there is, so the place
                        // goes on its own line.
                        PrayerWidgetCountdown(now: entry.date, date: next.date)
                            .font(.system(size: 11, weight: .medium))
                            .opacity(0.9)

                        Text(schedule.locationName)
                            .font(.system(size: 10, weight: .medium))
                            .opacity(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    PrayerWidgetLogo()
                }

                HStack(spacing: 4) {
                    ForEach(Prayer.obligatory) { prayer in
                        column(
                            prayer,
                            time: day.time(prayer),
                            schedule: schedule,
                            isNext: next.date == day.time(prayer)
                        )
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .foregroundColor(.white)
            .lineLimit(1)
        }
    }

    private func column(
        _ prayer: Prayer,
        time: Date,
        schedule: PrayerSchedule,
        isNext: Bool
    ) -> some View {
        VStack(spacing: 2) {
            Text(prayer.displayName)
                .font(.system(size: 10, weight: .semibold))

            PrayerWidgetScene(prayer: prayer, size: 24)

            Text(schedule.compactTimeText(time))
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            .white.opacity(isNext ? 0.24 : 0.08),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }
}

/// Lock Screen: the next prayer on one line.
struct PrayerWidgetInlineView: View {
    let entry: PrayerEntry

    var body: some View {
        if let schedule = entry.schedule, let next = entry.nextCountdown {
            Text("\(next.prayer.displayName) \(schedule.timeText(next.date))")
        } else {
            Text(NSLocalizedString("widget_prayer_title", comment: ""))
        }
    }
}

struct PrayerWidgetCircularView: View {
    let entry: PrayerEntry

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()

            if let schedule = entry.schedule, let next = entry.nextCountdown {
                VStack(spacing: 0) {
                    Text(next.prayer.displayName)
                        .font(.system(size: 11, weight: .semibold))
                    Text(schedule.compactTimeText(next.date))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(4)
            } else {
                Image(systemName: "clock")
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct PrayerWidgetRectangularView: View {
    let entry: PrayerEntry

    var body: some View {
        if let schedule = entry.schedule, let next = entry.nextCountdown {
            VStack(alignment: .leading, spacing: 1) {
                Text(next.prayer.displayName)
                    .font(.headline)
                    .widgetAccentable()
                Text(schedule.timeText(next.date))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                PrayerWidgetCountdown(now: entry.date, date: next.date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(NSLocalizedString("widget_prayer_empty", comment: ""))
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Before prayer times are set up, or once the saved days have run out.
struct PrayerWidgetEmptyView: View {
    let entry: PrayerEntry

    var body: some View {
        VStack(spacing: 8) {
            Image(Prayer.dhuhr.illustration)
                .resizable()
                .scaledToFit()
                .frame(width: 52, height: 52)
                .accessibilityHidden(true)

            Text(
                NSLocalizedString(
                    entry.schedule == nil ? "widget_prayer_empty" : "widget_prayer_stale",
                    comment: ""
                )
            )
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.title)
            .multilineTextAlignment(.center)
        }
    }
}
