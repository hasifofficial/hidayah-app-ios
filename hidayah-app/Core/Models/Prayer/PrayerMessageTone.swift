//
//  PrayerMessageTone.swift
//  hidayah-app
//

import Foundation

/// How prayer notifications are worded.
enum PrayerMessageTone: String, Codable, CaseIterable, Identifiable, Sendable {
    /// What and where, plainly.
    case simple
    case gentle
    case encouraging
    /// As few words as possible; the title already has the prayer and time.
    case brief

    var id: String { rawValue }

    var title: String {
        NSLocalizedString("prayer_tone_\(rawValue)", comment: "")
    }

    /// What the notification says when `prayer` begins.
    func message(for prayer: Prayer, placeName: String) -> String {
        switch self {
        case .simple:
            return String(
                format: NSLocalizedString("push_notification_prayer_body", comment: ""),
                prayer.displayName,
                placeName
            )
        case .gentle, .encouraging:
            // Worded for each prayer.
            return NSLocalizedString(
                "push_notification_prayer_\(rawValue)_\(prayer.rawValue)",
                comment: ""
            )
        case .brief:
            return NSLocalizedString("push_notification_prayer_brief_body", comment: "")
        }
    }

    /// What the early reminder says.
    func reminder(for prayer: Prayer, minutes: Int) -> String {
        let key = self == .simple
            ? "push_notification_prayer_reminder_body"
            : "push_notification_prayer_\(rawValue)_reminder"
        return String(
            format: NSLocalizedString(key, comment: ""),
            prayer.displayName,
            minutes
        )
    }
}
