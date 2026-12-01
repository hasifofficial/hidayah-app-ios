//
//  PrayerNotificationSchedulerTests.swift
//  hidayah-app-tests
//

import UserNotifications
import XCTest
@testable import hidayah_app

@MainActor
final class PrayerNotificationSchedulerTests: XCTestCase {
    private let now = PrayerFixtures.date(2, 10)
    private let prefix = NotificationIdentifier.prayerPrefix

    private func requests(
        days: ClosedRange<Int> = 2...2,
        _ change: (inout PrayerSettings) -> Void = { _ in }
    ) -> [UNNotificationRequest] {
        var settings = PrayerSettings()
        change(&settings)
        return PrayerNotificationScheduler.requests(
            for: PrayerFixtures.schedule(days: days),
            settings: settings,
            now: now
        )
    }

    func test_requests_should_coverTheRestOfTheDay() {
        // Arrange & Act
        let identifiers = requests().map(\.identifier)

        // Assert
        XCTAssertEqual(identifiers, ["dhuhr", "asr", "maghrib", "isha"].map { "\(prefix)2026-12-02-\($0)" })
    }

    func test_requests_should_fireAtTheExactMoment() throws {
        // Arrange & Act
        let request = try XCTUnwrap(requests().first)

        // Assert
        let trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger)
        XCTAssertFalse(trigger.repeats)
        XCTAssertEqual(trigger.dateComponents.timeZone, PrayerFixtures.timeZone)
        let date = Calendar(identifier: .gregorian).date(from: trigger.dateComponents)
        XCTAssertEqual(date, PrayerFixtures.date(2, 13, 2))
    }

    func test_requests_should_describeThePrayerAndOpenPrayerTimes() throws {
        // Arrange & Act
        let content = try XCTUnwrap(requests().first).content

        // Assert
        XCTAssertTrue(content.title.hasPrefix("Dhuhr · "))
        XCTAssertEqual(content.body, "It’s time for Dhuhr in Kuala Lumpur.")
        XCTAssertEqual(content.userInfo["url"] as? String, "hidayahapp://inAppDeeplink/prayer")
        XCTAssertEqual(content.sound, .default)
    }

    func test_requests_should_useTheChosenTone() {
        // Arrange & Act
        let bodies = PrayerMessageTone.allCases.map { tone in
            requests { $0.messageTone = tone }.first?.content.body
        }

        // Assert
        XCTAssertEqual(bodies, [
            "It’s time for Dhuhr in Kuala Lumpur.",
            "Set the day down for a while. It’s time for Dhuhr.",
            "Halfway through the day! Pause and pray Dhuhr.",
            "Time to pray."
        ])
    }

    func test_reminders_should_useTheChosenTone() {
        // Arrange & Act
        let bodies = PrayerMessageTone.allCases.map { tone in
            requests {
                $0.messageTone = tone
                $0.reminderMinutes = 15
            }.first?.content.body
        }

        // Assert
        XCTAssertEqual(bodies, [
            "Dhuhr is in 15 minutes.",
            "Dhuhr is in 15 minutes. Slow down and get ready.",
            "15 minutes to Dhuhr. Make wudu and be early!",
            "Dhuhr in 15 minutes."
        ])
    }

    func test_messages_should_beWrittenForEveryToneAndPrayer() {
        // Arrange
        let prayers = Prayer.allCases.filter(\.canNotify)

        // Act
        let missing = PrayerMessageTone.allCases.flatMap { tone in
            prayers.map { tone.message(for: $0, placeName: "KL") }
        }.filter { $0.hasPrefix("push_notification") }

        // Assert
        XCTAssertEqual(missing, [])
        XCTAssertFalse(PrayerMessageTone.allCases.contains { $0.title.hasPrefix("prayer_") })
    }

    func test_requests_should_haveNoSound_when_silent() throws {
        // Arrange & Act
        let content = try XCTUnwrap(requests { $0.azanSound = .silent }.first).content

        // Assert
        XCTAssertNil(content.sound)
    }

    func test_requests_should_playTheAzan_when_chosen() throws {
        // Arrange & Act
        let content = try XCTUnwrap(requests { $0.azanSound = .mishary2 }.first).content

        // Assert
        XCTAssertEqual(content.sound, UNNotificationSound(named: UNNotificationSoundName("azan_mishary2.caf")))
    }

    func test_requests_should_playTheAzanOnlyForObligatoryPrayers() throws {
        // Arrange & Act
        let requests = requests(days: 3...3) {
            $0.azanSound = .nafees
            $0.setNotifies(true, for: .israk)
            $0.setNotifies(true, for: .dhuha)
            $0.reminderMinutes = 10
        }
        let azan = UNNotificationSound(named: UNNotificationSoundName("azan_nafees.caf"))
        let withAzan = requests.filter { $0.content.sound == azan }.map(\.identifier)
        let others = requests.filter { $0.content.sound != azan }

        // Assert
        XCTAssertEqual(withAzan, ["fajr", "dhuhr", "asr", "maghrib", "isha"].map { "\(prefix)2026-12-03-\($0)" })
        XCTAssertEqual(others.filter { $0.identifier.hasSuffix("-reminder") }.count, 5)
        XCTAssertEqual(others.count, 7, "Israk, Dhuha and the reminders")
        XCTAssertTrue(others.allSatisfy { $0.content.sound == .default })
    }

    func test_requests_should_leaveOutMutedPrayers() {
        // Arrange & Act
        let identifiers = requests { $0.setNotifies(false, for: .asr) }.map(\.identifier)

        // Assert
        XCTAssertEqual(identifiers, ["dhuhr", "maghrib", "isha"].map { "\(prefix)2026-12-02-\($0)" })
    }

    func test_requests_should_addReminders_when_chosen() throws {
        // Arrange & Act
        let requests = requests { $0.reminderMinutes = 15 }

        // Assert
        XCTAssertEqual(requests.count, 8)
        let first = try XCTUnwrap(requests.first)
        XCTAssertEqual(first.identifier, "\(prefix)2026-12-02-dhuhr-reminder")
        XCTAssertEqual(first.content.body, "Dhuhr is in 15 minutes.")
    }

    func test_requests_should_includeSunnah_when_turnedOn() throws {
        // Arrange & Act
        let requests = requests(days: 3...3) {
            $0.setNotifies(true, for: .dhuha)
            $0.reminderMinutes = 10
        }
        let dhuha = requests.filter { $0.identifier.contains("-dhuha") }

        // Assert
        XCTAssertEqual(dhuha.map(\.identifier), ["\(prefix)2026-12-03-dhuha"], "No early reminder")
        XCTAssertEqual(dhuha.first?.content.sound, .default)
        XCTAssertFalse(requests.contains { $0.identifier.contains("-israk") })
    }

    func test_requests_should_beEmpty_when_notificationsAreOff() {
        // Arrange & Act
        let requests = requests { $0.notificationsEnabled = false }

        // Assert
        XCTAssertTrue(requests.isEmpty)
    }

    func test_requests_should_keepTheSoonest_when_overTheLimit() {
        // Arrange & Act
        let requests = requests(days: 1...20)

        // Assert
        XCTAssertEqual(requests.count, PrayerNotificationScheduler.limit)
        XCTAssertEqual(requests.first?.identifier, "\(prefix)2026-12-02-dhuhr")
        XCTAssertEqual(requests.last?.identifier, "\(prefix)2026-12-12-isha")
    }

    func test_sync_should_removeOnlyOutdatedPrayerNotifications() async {
        // Arrange
        let center = FakeNotificationCenter()
        center.pending = ["\(prefix)2026-11-30-isha", NotificationIdentifier.kahfReminder.rawValue]
        let sut = PrayerNotificationScheduler(center: center)

        // Act
        sut.sync(schedule: PrayerFixtures.schedule(days: 2...2), settings: PrayerSettings(), now: now)
        await sut.syncTask?.value

        // Assert
        XCTAssertEqual(center.removed, [["\(prefix)2026-11-30-isha"]])
        XCTAssertTrue(center.pending.contains(NotificationIdentifier.kahfReminder.rawValue))
        XCTAssertEqual(center.scheduled.count, 4)
    }

    func test_sync_should_letTheLatestWin() async {
        // Arrange
        let center = FakeNotificationCenter()
        let sut = PrayerNotificationScheduler(center: center)

        // Act
        sut.sync(schedule: PrayerFixtures.schedule(days: 2...2), settings: PrayerSettings(), now: now)
        let first = sut.syncTask
        sut.sync(schedule: nil, settings: PrayerSettings(), now: now)
        await first?.value
        await sut.syncTask?.value

        // Assert
        XCTAssertTrue(center.scheduled.isEmpty)
    }
}
