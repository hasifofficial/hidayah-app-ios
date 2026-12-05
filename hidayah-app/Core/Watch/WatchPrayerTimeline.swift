//
//  WatchPrayerTimeline.swift
//  hidayah-app
//

import Foundation

/// What a Watch complication shows from one moment on.
struct WatchPrayerEntryContent: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// The next prayer, counting down from the one before it.
        case upcoming(next: PrayerMoment, previous: Date)
        case notSynced
        case off
        case noPlace
        /// The saved days have run out.
        case stale
    }

    let date: Date
    let kind: Kind
    /// For formatting times in the place's time zone; nil without times.
    let schedule: PrayerSchedule?

    var next: PrayerMoment? {
        if case .upcoming(let next, _) = kind { return next }
        return nil
    }

    /// From the prayer before to the next one, for a gauge that fills on its
    /// own. Empty without a next prayer.
    var interval: ClosedRange<Date>? {
        guard case .upcoming(let next, let previous) = kind else { return nil }
        return min(previous, next.date)...next.date
    }
}

/// The Watch complications' timeline: one entry now and one as each shown
/// time begins, when the next one changes. The shown times are the five
/// prayers, plus Israk and Dhuha unless they're hidden in the app.
/// Countdowns tick on their own between entries.
enum WatchPrayerTimeline {
    /// How far ahead a timeline reaches. WidgetKit asks again at its end, and
    /// the Watch app reloads it whenever new times arrive.
    static let span: TimeInterval = 48 * 60 * 60
    /// Where the gauge starts when no earlier prayer is known.
    static let fallbackGaugeSpan: TimeInterval = 6 * 60 * 60

    struct Result: Equatable {
        let entries: [WatchPrayerEntryContent]
        /// When to build the timeline again; nil waits for the Watch app.
        let reloadDate: Date?
    }

    static func make(for status: WatchPrayerStatus, now: Date) -> Result {
        let schedule: PrayerSchedule
        switch status {
        case .notSynced: return single(.notSynced, now: now)
        case .off: return single(.off, now: now)
        case .noPlace: return single(.noPlace, now: now)
        case .schedule(let saved): schedule = saved
        }

        let end = now.addingTimeInterval(span)
        let changes = shownMoments(in: schedule)
            .filter { $0.date > now && $0.date <= end }
            .map(\.date)

        let entries = ([now] + changes).map { content(at: $0, in: schedule) }
        // Once the days run out only new times from the iPhone help.
        let reloadDate = entries.last?.next == nil ? nil : changes.last ?? end
        return Result(entries: entries, reloadDate: reloadDate)
    }

    static func content(at date: Date, in schedule: PrayerSchedule) -> WatchPrayerEntryContent {
        let shown = shownMoments(in: schedule)
        guard let next = shown.first(where: { $0.date > date }) else {
            return WatchPrayerEntryContent(date: date, kind: .stale, schedule: schedule)
        }
        let previous = shown.last { $0.date <= date }?.date
            ?? next.date.addingTimeInterval(-fallbackGaugeSpan)
        return WatchPrayerEntryContent(
            date: date,
            kind: .upcoming(next: next, previous: previous),
            schedule: schedule
        )
    }

    /// Whether a complication counts down to `prayer`: the five prayers
    /// always, Israk and Dhuha when the app shows them, sunrise never.
    static func shows(_ prayer: Prayer, in schedule: PrayerSchedule) -> Bool {
        prayer.isObligatory || (prayer.isSunnah && schedule.hidden?.contains(prayer) != true)
    }

    private static func shownMoments(in schedule: PrayerSchedule) -> [PrayerMoment] {
        schedule.moments.filter { shows($0.prayer, in: schedule) }
    }

    private static func single(_ kind: WatchPrayerEntryContent.Kind, now: Date) -> Result {
        Result(entries: [WatchPrayerEntryContent(date: now, kind: kind, schedule: nil)], reloadDate: nil)
    }
}

/// One of the five prayers in the complication that lists them all.
struct WatchPrayerDayTime: Equatable, Sendable {
    let prayer: Prayer
    let date: Date
    /// The next of the five prayers.
    let isNext: Bool
}

extension WatchPrayerEntryContent {
    /// The five prayers of the day the next one falls on: today's until
    /// Isha begins, then tomorrow's. Israk and Dhuha are left out to fit.
    /// Empty without a next prayer.
    var dayTimes: [WatchPrayerDayTime] {
        guard case .upcoming = kind,
              let schedule,
              let next = schedule.next(after: date),
              let day = schedule.day(at: next.date) else {
            return []
        }
        return Prayer.obligatory.map {
            WatchPrayerDayTime(prayer: $0, date: day.time($0), isNext: $0 == next.prayer)
        }
    }
}
