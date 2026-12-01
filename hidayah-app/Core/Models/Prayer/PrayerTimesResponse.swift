//
//  PrayerTimesResponse.swift
//  hidayah-app
//

import Foundation

/// The Aladhan calendar response, with ISO 8601 times.
struct PrayerTimesResponse: Codable {
    let code: Int?
    let status: String?
    let data: [Day]?

    struct Day: Codable {
        let timings: Timings
        let date: DateInfo
        let meta: Meta?
    }

    struct Timings: Codable {
        let fajr: String
        let sunrise: String
        let dhuhr: String
        let asr: String
        let maghrib: String
        let isha: String

        private enum CodingKeys: String, CodingKey {
            case fajr = "Fajr"
            case sunrise = "Sunrise"
            case dhuhr = "Dhuhr"
            case asr = "Asr"
            case maghrib = "Maghrib"
            case isha = "Isha"
        }
    }

    struct DateInfo: Codable {
        let gregorian: Gregorian
    }

    struct Gregorian: Codable {
        /// "01-12-2026".
        let date: String
    }

    struct Meta: Codable {
        let method: Method?
    }

    struct Method: Codable {
        let id: Int?
        let name: String?
    }
}

extension PrayerTimesResponse {
    /// The days that can be read and whose times make sense.
    var days: [PrayerDay] {
        (data ?? []).compactMap(\.prayerDay)
    }

    /// The authority the times were worked out by.
    var methodName: String? {
        data?.first?.meta?.method?.name
    }
}

private extension PrayerTimesResponse.Day {
    var prayerDay: PrayerDay? {
        let parts = date.gregorian.date.split(separator: "-")
        guard parts.count == 3,
              let fajr = Self.parse(timings.fajr),
              let sunrise = Self.parse(timings.sunrise),
              let dhuhr = Self.parse(timings.dhuhr),
              let asr = Self.parse(timings.asr),
              let maghrib = Self.parse(timings.maghrib),
              var isha = Self.parse(timings.isha) else {
            return nil
        }

        // Isha can fall after midnight in summer while the API still
        // stamps it with the same day.
        if isha < maghrib, isha < fajr {
            isha = isha.addingTimeInterval(24 * 60 * 60)
        }

        let day = PrayerDay(
            dayKey: "\(parts[2])-\(parts[1])-\(parts[0])",
            fajr: fajr,
            sunrise: sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha
        )
        return day.isInOrder ? day : nil
    }

    static func parse(_ text: String) -> Date? {
        try? Date(text, strategy: .iso8601)
    }
}
