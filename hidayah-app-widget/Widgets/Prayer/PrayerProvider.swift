//
//  PrayerProvider.swift
//  hidayah-app-widget
//

import SwiftUI
import WidgetKit

struct PrayerEntry: TimelineEntry {
    let date: Date
    /// Nil until prayer times are set up in the app, or while the feature
    /// is off.
    let schedule: PrayerSchedule?

    /// The next of the five prayers, for the Home Screen widgets.
    var next: PrayerMoment? { schedule?.next(after: date) }
    /// The next time to count down to on the Lock Screen: like the Watch,
    /// Israk and Dhuha too unless they're hidden in the app.
    var nextCountdown: PrayerMoment? { schedule?.nextCountdown(after: date) }
    var day: PrayerDay? { schedule?.day(at: date) }
}

struct PrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        Self.sampleEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        let saved: PrayerSchedule? = Storage.loadObject(key: .prayerSchedule)
        completion(
            saved.map { PrayerEntry(date: Date(), schedule: $0) } ?? Self.sampleEntry(date: Date())
        )
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        completion(Self.timeline(for: Storage.loadObject(key: .prayerSchedule), now: Date()))
    }

    static func sampleEntry(date: Date) -> PrayerEntry {
        PrayerEntry(date: date, schedule: .sample(on: date))
    }

    /// An entry now, one as each time begins and one at midnight, when the
    /// day's times change. The app reloads the widget when times change.
    static func timeline(for schedule: PrayerSchedule?, now: Date) -> Timeline<PrayerEntry> {
        guard let schedule else {
            return Timeline(entries: [PrayerEntry(date: now, schedule: nil)], policy: .never)
        }

        // The widget only needs the days around its timeline.
        let window = schedule.window(from: now, days: 5)
        let end = now.addingTimeInterval(48 * 60 * 60)
        let calendar = PrayerSchedule.calendar(in: schedule.timeZone)
        let midnights = (1...2).compactMap {
            calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: now))
        }
        let changes = (window.moments.map(\.date) + midnights)
            .filter { $0 > now && $0 <= end }
            .sorted()

        return Timeline(
            entries: ([now] + changes).map { PrayerEntry(date: $0, schedule: window) },
            policy: .atEnd
        )
    }
}
