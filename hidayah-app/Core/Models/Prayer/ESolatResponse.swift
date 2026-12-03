//
//  ESolatResponse.swift
//  hidayah-app
//

import Foundation

/// JAKIM's e-Solat timetable for one zone.
struct ESolatResponse: Codable {
    let status: String?
    let zone: String?
    let prayerTime: [Day]

    struct Day: Codable {
        /// "01-Dis-2026": the months are in Malay.
        let date: String
        /// "05:52:00", in Malaysian time, as are the rest.
        let fajr: String
        let syuruk: String
        let dhuha: String?
        let dhuhr: String
        let asr: String
        let maghrib: String
        let isha: String
    }

    static let timeZoneID = "Asia/Kuala_Lumpur"
}

extension ESolatResponse {
    /// The days that can be read and whose times make sense.
    var days: [PrayerDay] {
        prayerTime.compactMap(\.prayerDay)
    }
}

private extension ESolatResponse.Day {
    static let calendar = PrayerSchedule.calendar(
        in: TimeZone(identifier: ESolatResponse.timeZoneID) ?? .current
    )

    /// By their first three letters, with the English ones in case e-Solat
    /// answers in English.
    static let months: [String: Int] = [
        "jan": 1, "feb": 2, "mac": 3, "mar": 3, "apr": 4, "mei": 5, "may": 5, "jun": 6, "jul": 7,
        "ogo": 8, "aug": 8, "sep": 9, "okt": 10, "oct": 10, "nov": 11, "dis": 12, "dec": 12
    ]

    var prayerDay: PrayerDay? {
        let parts = date.split(separator: "-")
        guard parts.count == 3,
              let day = Int(parts[0]),
              let month = Self.months[parts[1].prefix(3).lowercased()],
              let year = Int(parts[2]) else {
            return nil
        }

        func time(_ text: String) -> Date? {
            let clock = text.split(separator: ":").compactMap { Int($0) }
            guard clock.count >= 2 else { return nil }
            return Self.calendar.date(from: DateComponents(
                year: year, month: month, day: day, hour: clock[0], minute: clock[1]
            ))
        }

        guard let fajr = time(fajr),
              let sunrise = time(syuruk),
              let dhuhr = time(dhuhr),
              let asr = time(asr),
              let maghrib = time(maghrib),
              let isha = time(isha) else {
            return nil
        }

        let prayerDay = PrayerDay(
            dayKey: String(format: "%04d-%02d-%02d", year, month, day),
            fajr: fajr,
            sunrise: sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha,
            dhuha: dhuha.flatMap(time),
            source: .eSolat
        )
        return prayerDay.isInOrder ? prayerDay : nil
    }
}
