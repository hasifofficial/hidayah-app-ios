//
//  PrayerSchedule.swift
//  hidayah-app
//

import Foundation

/// Where times came from.
enum PrayerTimesSource: String, Codable, Sendable {
    case aladhan
    /// JAKIM's official times.
    case eSolat
    /// MUIS's official times for Singapore, from the app's own server.
    case muis
    /// Kemenag's official times for an Indonesian city, from the app's own
    /// server.
    case kemenag

    /// The authority's page for its prayer times.
    var website: URL {
        switch self {
        case .aladhan: URL(string: "https://aladhan.com")!
        case .eSolat: URL(string: "https://www.e-solat.gov.my")!
        case .muis: URL(string: "https://www.muis.gov.sg/resources/islamic-calendar/")!
        case .kemenag: URL(string: "https://bimasislam.kemenag.go.id/jadwal-sholat")!
        }
    }
}

/// One day's times at one place.
struct PrayerDay: Codable, Equatable, Sendable {
    /// "2026-12-01", in the place's time zone.
    let dayKey: String
    var fajr: Date
    var sunrise: Date
    var dhuhr: Date
    var asr: Date
    var maghrib: Date
    var isha: Date
    /// Set once adjusted, or when the source gives them (e-Solat and Kemenag
    /// have Dhuha); otherwise they follow from sunrise.
    var israk: Date? = nil
    var dhuha: Date? = nil
    /// Nil is Aladhan. Kept per day, since Aladhan fills days an official
    /// source is missing.
    var source: PrayerTimesSource? = nil

    /// Minutes after sunrise, for a source without them. They follow the
    /// Federal Territories Mufti (Israk, 12 to 15 minutes) and JAKIM's
    /// published timetables (Dhuha, 25 minutes).
    static let israkMinutes = 15
    static let dhuhaMinutes = 25

    func time(_ prayer: Prayer) -> Date {
        switch prayer {
        case .fajr: return fajr
        case .sunrise: return sunrise
        case .israk: return israk ?? Self.after(sunrise, minutes: Self.israkMinutes)
        case .dhuha: return dhuha ?? Self.after(sunrise, minutes: Self.dhuhaMinutes)
        case .dhuhr: return dhuhr
        case .asr: return asr
        case .maghrib: return maghrib
        case .isha: return isha
        }
    }

    /// The times follow one another. Near the poles the API repeats a time
    /// for a sun that never rises or sets; such a day can't be relied on.
    var isInOrder: Bool {
        let times = [fajr, sunrise, dhuhr, asr, maghrib, isha]
        return zip(times, times.dropFirst()).allSatisfy { $0 < $1 }
    }

    /// The day with each time moved by the user's minutes.
    func adjusted(by minutes: [Prayer: Int]) -> PrayerDay {
        func moved(_ prayer: Prayer) -> Date {
            Self.after(time(prayer), minutes: minutes[prayer] ?? 0)
        }
        return PrayerDay(
            dayKey: dayKey,
            fajr: moved(.fajr),
            sunrise: moved(.sunrise),
            dhuhr: moved(.dhuhr),
            asr: moved(.asr),
            maghrib: moved(.maghrib),
            isha: moved(.isha),
            israk: Self.after(moved(.israk), minutes: minutes[.sunrise] ?? 0),
            dhuha: Self.after(moved(.dhuha), minutes: minutes[.sunrise] ?? 0),
            source: source
        )
    }

    private static func after(_ date: Date, minutes: Int) -> Date {
        date.addingTimeInterval(TimeInterval(minutes * 60))
    }
}

/// One prayer at one moment.
struct PrayerMoment: Equatable, Sendable {
    let prayer: Prayer
    let date: Date
}

/// Prayer times for a run of days at one place, ready to show: the user's
/// adjustments are already in. The app, the widget and the Watch all read
/// this.
struct PrayerSchedule: Codable, Equatable, Sendable {
    let placeName: String
    let timeZoneID: String
    let days: [PrayerDay]
    /// Times the user hides. They still count when finding the time of day.
    var hidden: [Prayer]? = nil
    /// The districts in the JAKIM zone, when the times are JAKIM's:
    /// "Gombak, Petaling, Sepang"; or the Kemenag city: "Kota Bandung".
    var zoneName: String? = nil

    /// Where the times are for: the zone when they are for all of it, else
    /// the place.
    var locationName: String { zoneName ?? placeName }

    /// The times to show, in order.
    var visiblePrayers: [Prayer] {
        Prayer.allCases.filter { hidden?.contains($0) != true }
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneID) ?? .current
    }

    func day(_ dayKey: String) -> PrayerDay? {
        days.first { $0.dayKey == dayKey }
    }

    /// The times of the place's calendar day that `date` falls on.
    func day(at date: Date) -> PrayerDay? {
        day(Self.dayKey(for: date, in: timeZone))
    }

    /// Every time in the schedule, in order.
    var moments: [PrayerMoment] {
        days
            .flatMap { day in Prayer.allCases.map { PrayerMoment(prayer: $0, date: day.time($0)) } }
            .sorted { $0.date < $1.date }
    }

    /// The time of day `date` falls in: the last one to have begun, such as
    /// yesterday's Isha before Fajr.
    func current(at date: Date) -> PrayerMoment? {
        moments.last { $0.date <= date }
    }

    /// The latest of the five prayers to have begun: Fajr until Dhuhr, even
    /// after sunrise.
    func latestPrayer(at date: Date) -> PrayerMoment? {
        moments.last { $0.date <= date && $0.prayer.isObligatory }
    }

    /// The next of the five prayers after `date`.
    func next(after date: Date) -> PrayerMoment? {
        moments.first { $0.date > date && $0.prayer.isObligatory }
    }

    /// Whether the countdowns on the Watch and the Lock Screen count down to
    /// `prayer`: the five prayers always, Israk and Dhuha when the app shows
    /// them, sunrise never.
    func countsDown(to prayer: Prayer) -> Bool {
        prayer.isObligatory || (prayer.isSunnah && hidden?.contains(prayer) != true)
    }

    /// The next time a countdown counts down to after `date`.
    func nextCountdown(after date: Date) -> PrayerMoment? {
        moments.first { $0.date > date && countsDown(to: $0.prayer) }
    }

    /// The schedule cut down to `count` days starting the day before `date`,
    /// so the time before Fajr still knows last night's Isha.
    func window(from date: Date, days count: Int) -> PrayerSchedule {
        let first = Self.dayKey(for: date.addingTimeInterval(-24 * 60 * 60), in: timeZone)
        return PrayerSchedule(
            placeName: placeName,
            timeZoneID: timeZoneID,
            days: Array(days.filter { $0.dayKey >= first }.prefix(count)),
            hidden: hidden,
            zoneName: zoneName
        )
    }

    /// "2026-12-01" for the day `date` falls on in `timeZone`.
    static func dayKey(for date: Date, in timeZone: TimeZone) -> String {
        let parts = calendar(in: timeZone).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    /// A time of day at the place, in the reader's format.
    func timeText(_ date: Date, locale: Locale = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    /// The time without AM or PM, for tight spaces.
    func compactTimeText(_ date: Date, locale: Locale = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("jmm")
        formatter.dateFormat = formatter.dateFormat
            .replacingOccurrences(of: "a", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return formatter.string(from: date)
    }
}

extension PrayerSchedule {
    /// Made-up times around `date`, for widget placeholders and previews.
    static func sample(on date: Date, placeName: String = "Kuala Lumpur") -> PrayerSchedule {
        let timeZone = TimeZone.current
        let calendar = calendar(in: timeZone)
        let days = (-1...2).compactMap { offset -> PrayerDay? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: date) else { return nil }
            func at(_ hour: Int, _ minute: Int) -> Date {
                calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
            }
            return PrayerDay(
                dayKey: dayKey(for: day, in: timeZone),
                fajr: at(5, 41),
                sunrise: at(7, 3),
                dhuhr: at(13, 2),
                asr: at(16, 26),
                maghrib: at(19, 1),
                isha: at(20, 15)
            )
        }
        return PrayerSchedule(placeName: placeName, timeZoneID: timeZone.identifier, days: days)
    }
}
