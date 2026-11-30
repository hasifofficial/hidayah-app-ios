//
//  PrayerNotificationScheduler.swift
//  hidayah-app
//

import Foundation
import UserNotifications

/// Keeps the pending azan notifications matching the schedule and settings.
@MainActor
final class PrayerNotificationScheduler {
    static let shared = PrayerNotificationScheduler()

    /// iOS keeps at most 64 pending notifications for the app; the rest are
    /// left for the Al-Kahf reminder and the tracker's cheers.
    static let limit = 54

    private let center: NotificationScheduling
    /// Goes up with every sync, so one still waiting for the pending list
    /// gives way to the latest.
    private var generation = 0
    /// The sync under way, for tests to wait on.
    private(set) var syncTask: Task<Void, Never>?

    init(center: NotificationScheduling = UNUserNotificationCenter.current()) {
        self.center = center
    }

    /// Replaces the pending azan notifications. A nil schedule removes them
    /// all.
    func sync(schedule: PrayerSchedule?, settings: PrayerSettings, now: Date) {
        let requests = schedule.map {
            Self.requests(for: $0, settings: settings, now: now)
        } ?? []
        let wanted = Set(requests.map(\.identifier))

        generation += 1
        let current = generation
        syncTask = Task {
            let pending = await center.pendingIdentifiers()
            guard current == generation else { return }

            let outdated = pending.filter {
                $0.hasPrefix(NotificationIdentifier.prayerPrefix) && !wanted.contains($0)
            }
            if !outdated.isEmpty {
                center.removePending(identifiers: outdated)
            }
            requests.forEach(center.schedule)
        }
    }

    /// The notifications to have pending: the soonest ones, up to `limit`.
    static func requests(
        for schedule: PrayerSchedule,
        settings: PrayerSettings,
        now: Date
    ) -> [UNNotificationRequest] {
        guard settings.notificationsEnabled else { return [] }

        var planned: [(date: Date, request: UNNotificationRequest)] = []
        for day in schedule.days {
            for prayer in Prayer.allCases where settings.notifies(prayer) {
                let time = day.time(prayer)
                let identifier = "\(NotificationIdentifier.prayerPrefix)\(day.dayKey)-\(prayer.rawValue)"

                if time > now {
                    let content = azanContent(prayer, time: time, schedule: schedule, sound: settings.azanSound)
                    planned.append((time, request(identifier, content: content, at: time, in: schedule.timeZone)))
                }

                let reminder = time.addingTimeInterval(TimeInterval(-settings.reminderMinutes * 60))
                if prayer.isObligatory, settings.reminderMinutes > 0, reminder > now {
                    let content = reminderContent(prayer, time: time, schedule: schedule, minutes: settings.reminderMinutes)
                    planned.append((
                        reminder,
                        request("\(identifier)-reminder", content: content, at: reminder, in: schedule.timeZone)
                    ))
                }
            }
        }

        return planned
            .sorted { $0.date < $1.date }
            .prefix(limit)
            .map(\.request)
    }

    private static func azanContent(
        _ prayer: Prayer,
        time: Date,
        schedule: PrayerSchedule,
        sound: AzanSound
    ) -> UNMutableNotificationContent {
        let content = baseContent(prayer, time: time, schedule: schedule)
        content.body = String(
            format: NSLocalizedString("push_notification_prayer_body", comment: ""),
            prayer.displayName,
            schedule.placeName
        )
        switch sound {
        case .silent:
            content.sound = nil
        default:
            // The azan is only called for the obligatory prayers.
            content.sound = !prayer.isObligatory ? .default : sound.fileName(for: prayer)
                .map { UNNotificationSound(named: UNNotificationSoundName($0)) } ?? .default
        }
        return content
    }

    private static func reminderContent(
        _ prayer: Prayer,
        time: Date,
        schedule: PrayerSchedule,
        minutes: Int
    ) -> UNMutableNotificationContent {
        let content = baseContent(prayer, time: time, schedule: schedule)
        content.body = String(
            format: NSLocalizedString("push_notification_prayer_reminder_body", comment: ""),
            prayer.displayName,
            minutes
        )
        content.sound = .default
        return content
    }

    private static func baseContent(
        _ prayer: Prayer,
        time: Date,
        schedule: PrayerSchedule
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "\(prayer.displayName) · \(schedule.timeText(time))"
        content.userInfo = ["url": "hidayahapp://inAppDeeplink/prayer"]
        content.threadIdentifier = "prayer"
        return content
    }

    /// Fires at the moment itself, even if the phone has since moved to
    /// another time zone.
    private static func request(
        _ identifier: String,
        content: UNNotificationContent,
        at date: Date,
        in timeZone: TimeZone
    ) -> UNNotificationRequest {
        var components = PrayerSchedule.calendar(in: timeZone)
            .dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        components.timeZone = timeZone
        return UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
    }
}
