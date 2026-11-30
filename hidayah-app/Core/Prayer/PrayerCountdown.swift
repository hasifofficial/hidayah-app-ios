//
//  PrayerCountdown.swift
//  hidayah-app
//

import Foundation

/// How long until a prayer, as a clock or in words. Shared with the Watch.
enum PrayerCountdown {
    /// "05:52:13": hours, minutes and seconds, ending at "00:00:00".
    static func clock(from now: Date, to date: Date) -> String {
        let seconds = max(Int(date.timeIntervalSince(now).rounded(.up)), 0)
        return String(
            format: "%02d:%02d:%02d",
            seconds / 3600,
            seconds / 60 % 60,
            seconds % 60
        )
    }

    /// "in 1 hr 24 min"; "in less than a minute" at the end.
    static func text(from now: Date, to date: Date) -> String {
        // Rounded up, so it reads one minute until the prayer begins.
        let minutes = Int((date.timeIntervalSince(now) / 60).rounded(.up))
        guard minutes > 0 else {
            return NSLocalizedString("prayer_countdown_now", comment: "")
        }

        if minutes < 60 {
            return String(format: NSLocalizedString("prayer_countdown_minutes", comment: ""), minutes)
        }
        if minutes % 60 == 0 {
            return String(format: NSLocalizedString("prayer_countdown_hours", comment: ""), minutes / 60)
        }
        return String(
            format: NSLocalizedString("prayer_countdown_hours_minutes", comment: ""),
            minutes / 60,
            minutes % 60
        )
    }
}
