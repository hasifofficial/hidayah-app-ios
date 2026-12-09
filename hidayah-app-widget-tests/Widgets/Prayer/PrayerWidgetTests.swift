//
//  PrayerWidgetTests.swift
//  hidayah-app-widget-tests
//

import SwiftUI
import WidgetKit
import XCTest

@MainActor
final class PrayerWidgetTests: XCTestCase {
    private let size = CGSize(width: 400, height: 400)

    private func date(_ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date())!
    }

    private func entry(_ now: Date) -> PrayerEntry {
        PrayerEntry(date: now, schedule: .sample(on: now))
    }

    func test_timeline_should_changeAtEachTimeAndMidnight() {
        // Arrange
        let now = date(10)

        // Act
        let timeline = PrayerProvider.timeline(for: .sample(on: now), now: now)

        // Assert
        let dates = timeline.entries.map(\.date)
        XCTAssertEqual(Array(dates.prefix(5)), [now, date(13, 2), date(16, 26), date(19, 1), date(20, 15)])
        let midnight = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))!
        XCTAssertTrue(dates.contains(midnight))
        XCTAssertEqual(timeline.entries[1].next?.prayer, .asr)
    }

    func test_timeline_should_showSetUp_when_nothingIsSaved() {
        // Arrange & Act
        let timeline = PrayerProvider.timeline(for: nil, now: date(10))

        // Assert
        XCTAssertEqual(timeline.entries.count, 1)
        XCTAssertNil(timeline.entries.first?.schedule)
    }

    func test_smallView_should_showNextPrayer() {
        // Arrange & Act
        let host = ViewHost(PrayerWidgetEntryView(entry: entry(date(10)), family: .systemSmall), size: size)

        // Assert
        XCTAssertTrue(host.contains(Prayer.dhuhr.displayName), "\(host.labels())")
        XCTAssertTrue(host.contains("Kuala Lumpur"))
    }

    func test_mediumView_should_listTheFivePrayers() {
        // Arrange & Act
        let host = ViewHost(PrayerWidgetEntryView(entry: entry(date(10)), family: .systemMedium), size: size)

        // Assert
        for prayer in Prayer.obligatory {
            XCTAssertTrue(host.contains(prayer.displayName), "\(host.labels())")
        }
    }

    func test_lockScreenViews_should_showNextPrayer() {
        // Arrange
        let families: [WidgetFamily] = [.accessoryInline, .accessoryCircular, .accessoryRectangular]

        // Act
        let missing = families.filter {
            !ViewHost(PrayerWidgetEntryView(entry: entry(date(10)), family: $0), size: size).contains(Prayer.dhuhr.displayName)
        }

        // Assert
        XCTAssertEqual(missing, [])
    }

    func test_lockScreenViews_should_showIsrak_when_shownInApp() {
        // Arrange
        let families: [WidgetFamily] = [.accessoryInline, .accessoryCircular, .accessoryRectangular]
        let now = date(7)

        // Act
        let missing = families.filter {
            !ViewHost(PrayerWidgetEntryView(entry: entry(now), family: $0), size: size).contains(Prayer.israk.displayName)
        }

        // Assert
        XCTAssertEqual(missing, [])
    }

    func test_lockScreenViews_should_skipIsrakAndDhuha_when_hiddenInApp() {
        // Arrange
        let families: [WidgetFamily] = [.accessoryInline, .accessoryCircular, .accessoryRectangular]
        let now = date(7)
        var schedule = PrayerSchedule.sample(on: now)
        schedule.hidden = [.israk, .dhuha]
        let entry = PrayerEntry(date: now, schedule: schedule)

        // Act
        let missing = families.filter {
            !ViewHost(PrayerWidgetEntryView(entry: entry, family: $0), size: size).contains(Prayer.dhuhr.displayName)
        }

        // Assert
        XCTAssertEqual(missing, [])
    }

    func test_smallView_should_skipIsrak_when_shownInApp() {
        // Arrange & Act
        let host = ViewHost(PrayerWidgetEntryView(entry: entry(date(7)), family: .systemSmall), size: size)

        // Assert
        XCTAssertTrue(host.contains(Prayer.dhuhr.displayName), "\(host.labels())")
    }

    func test_emptyView_should_askToSetUp() {
        // Arrange
        let entry = PrayerEntry(date: date(10), schedule: nil)

        // Act
        let host = ViewHost(PrayerWidgetEntryView(entry: entry, family: .systemSmall), size: size)

        // Assert
        XCTAssertTrue(host.contains(NSLocalizedString("widget_prayer_empty", comment: "")), "\(host.labels())")
    }

    func test_emptyView_should_askToOpenTheApp_when_daysRanOut() {
        // Arrange
        let now = date(10)
        let old = PrayerSchedule.sample(on: now.addingTimeInterval(-30 * 24 * 60 * 60))

        // Act
        let host = ViewHost(
            PrayerWidgetEntryView(entry: PrayerEntry(date: now, schedule: old), family: .systemMedium),
            size: size
        )

        // Assert
        XCTAssertTrue(host.contains(NSLocalizedString("widget_prayer_stale", comment: "")), "\(host.labels())")
    }
}
