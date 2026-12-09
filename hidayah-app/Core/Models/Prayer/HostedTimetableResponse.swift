//
//  HostedTimetableResponse.swift
//  hidayah-app
//

import Foundation

/// One year of an authority's times for one place, as the app's server
/// keeps them.
struct HostedTimetableResponse: Codable {
    let format: Int
    let year: Int
    let place: Place
    let days: [Day]

    struct Place: Codable {
        /// The times are local to it.
        let timeZone: String
    }

    struct Day: Codable {
        /// "2027-01-01".
        let date: String
        /// "05:44", 24-hour, as are the rest.
        let fajr: String
        let sunrise: String
        let dhuha: String?
        let dhuhr: String
        let asr: String
        let maghrib: String
        let isha: String
    }

    /// The only format this build reads.
    static let supportedFormat = 1
}

extension HostedTimetableResponse {
    /// The days that can be read and whose times make sense, tagged with
    /// `source`.
    func days(source: PrayerTimesSource) -> [PrayerDay] {
        guard format == Self.supportedFormat, let timeZone = TimeZone(identifier: place.timeZone) else {
            return []
        }
        let calendar = PrayerSchedule.calendar(in: timeZone)
        return days.compactMap { $0.prayerDay(calendar: calendar, source: source) }
    }
}

private extension HostedTimetableResponse.Day {
    func prayerDay(calendar: Calendar, source: PrayerTimesSource) -> PrayerDay? {
        let parts = date.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }

        func time(_ text: String) -> Date? {
            let clock = text.split(separator: ":").compactMap { Int($0) }
            guard clock.count == 2 else { return nil }
            return calendar.date(from: DateComponents(
                year: parts[0], month: parts[1], day: parts[2], hour: clock[0], minute: clock[1]
            ))
        }

        guard let fajr = time(fajr),
              let sunrise = time(sunrise),
              let dhuhr = time(dhuhr),
              let asr = time(asr),
              let maghrib = time(maghrib),
              let isha = time(isha) else {
            return nil
        }

        let prayerDay = PrayerDay(
            dayKey: String(format: "%04d-%02d-%02d", parts[0], parts[1], parts[2]),
            fajr: fajr,
            sunrise: sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha,
            dhuha: dhuha.flatMap(time),
            source: source
        )
        return prayerDay.isInOrder ? prayerDay : nil
    }
}
