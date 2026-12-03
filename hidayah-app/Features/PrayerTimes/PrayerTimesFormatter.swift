//
//  PrayerTimesFormatter.swift
//  hidayah-app
//

import Foundation

/// The wording around prayer times.
enum PrayerTimesFormatter {
    static func problem(_ problem: PrayerTimesManager.Problem) -> String {
        switch problem {
        case .locationDenied:
            return NSLocalizedString("prayer_problem_location_denied", comment: "")
        case .locationUnavailable:
            return NSLocalizedString("prayer_problem_location_unavailable", comment: "")
        case .downloadFailed:
            return NSLocalizedString("prayer_problem_download", comment: "")
        case .noTimes:
            return NSLocalizedString("prayer_problem_no_times", comment: "")
        }
    }

    /// "+2 min", "0 min".
    static func adjustment(_ minutes: Int) -> String {
        let sign = minutes > 0 ? "+" : (minutes < 0 ? "−" : "")
        return sign + String(
            format: NSLocalizedString("prayer_minutes_format", comment: ""),
            abs(minutes)
        )
    }

    static func reminder(_ minutes: Int) -> String {
        guard minutes > 0 else { return NSLocalizedString("prayer_reminder_off", comment: "") }
        return String(format: NSLocalizedString("prayer_reminder_format", comment: ""), minutes)
    }
}
