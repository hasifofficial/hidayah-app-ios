//
//  WatchPrayerTimelineTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class WatchPrayerTimelineTests: XCTestCase {
    /// Israk and Dhuha hidden, so only the five prayers count.
    private let schedule = PrayerFixtures.schedule(days: 1...5, hiding: Prayer.sunnah)

    func test_make_should_startWithAnEntryNow() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        XCTAssertEqual(result.entries.first?.date, now)
        XCTAssertEqual(result.entries.first?.next, PrayerMoment(prayer: .dhuhr, date: PrayerFixtures.date(2, 13, 2)))
    }

    func test_make_should_addAnEntryAtEachOfTheFivePrayers() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert: Dhuhr on the 2nd to Dhuhr on the 4th, 48 hours on.
        let dates = result.entries.dropFirst().map(\.date)
        XCTAssertEqual(dates.count, 10)
        XCTAssertEqual(dates.first, PrayerFixtures.date(2, 13, 2))
        XCTAssertEqual(dates.last, PrayerFixtures.date(4, 5, 41))
        XCTAssertEqual(dates, dates.sorted())
    }

    func test_make_should_skipSunriseIsrakAndDhuha_when_theyAreHidden() {
        // Arrange
        let now = PrayerFixtures.date(2, 4)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        let dates = Set(result.entries.map(\.date))
        XCTAssertFalse(dates.contains(PrayerFixtures.date(2, 7, 3)))
        XCTAssertFalse(dates.contains(PrayerFixtures.date(2, 7, 18)))
        XCTAssertFalse(dates.contains(PrayerFixtures.date(2, 7, 28)))
        XCTAssertTrue(dates.contains(PrayerFixtures.date(2, 5, 41)))
        XCTAssertEqual(result.entries.first { $0.date == PrayerFixtures.date(2, 5, 41) }?.next?.prayer, .dhuhr)
    }

    func test_make_should_countDownToIsrakAndDhuha_when_theyAreShown() {
        // Arrange
        let shown = PrayerFixtures.schedule(days: 1...5)
        let now = PrayerFixtures.date(2, 6)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(shown), now: now)

        // Assert: Israk at 7:18 and Dhuha at 7:28, then Dhuhr; never sunrise.
        let upcoming = result.entries.prefix(4).compactMap(\.next)
        XCTAssertEqual(upcoming.map(\.prayer), [.israk, .dhuha, .dhuhr, .asr])
        XCTAssertEqual(result.entries[1].date, PrayerFixtures.date(2, 7, 18))
        XCTAssertFalse(result.entries.contains { $0.date == PrayerFixtures.date(2, 7, 3) })
        XCTAssertFalse(result.entries.contains { $0.next?.prayer == .sunrise })
    }

    func test_make_should_startTheGaugeAtDhuha_when_dhuhaIsShown() {
        // Arrange
        let shown = PrayerFixtures.schedule(days: 1...5)
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(shown), now: now)

        // Assert
        XCTAssertEqual(result.entries.first?.interval, PrayerFixtures.date(2, 7, 28)...PrayerFixtures.date(2, 13, 2))
    }

    func test_make_should_countDownToDhuhaOnly_when_onlyIsrakIsHidden() {
        // Arrange
        let schedule = PrayerFixtures.schedule(days: 1...5, hiding: [.israk])
        let now = PrayerFixtures.date(2, 6)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        XCTAssertEqual(result.entries.first?.next?.prayer, .dhuha)
        XCTAssertEqual(result.entries.first?.interval, PrayerFixtures.date(2, 5, 41)...PrayerFixtures.date(2, 7, 28))
    }

    func test_make_should_showTheFollowingPrayer_when_aPrayerBegins() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        let atAsr = result.entries.first { $0.date == PrayerFixtures.date(2, 16, 26) }
        XCTAssertEqual(atAsr?.next?.prayer, .maghrib)
        XCTAssertEqual(atAsr?.interval, PrayerFixtures.date(2, 16, 26)...PrayerFixtures.date(2, 19, 1))
    }

    func test_make_should_startTheGaugeAtLastNightsIsha_when_beforeFajr() {
        // Arrange
        let now = PrayerFixtures.date(3, 2)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        XCTAssertEqual(result.entries.first?.interval, PrayerFixtures.date(2, 20, 15)...PrayerFixtures.date(3, 5, 41))
    }

    func test_make_should_reloadAtTheLastEntry() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        XCTAssertEqual(result.reloadDate, result.entries.last?.date)
    }

    func test_make_should_endStale_when_daysRunOut() {
        // Arrange
        let short = PrayerFixtures.schedule(days: 1...2)
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(short), now: now)

        // Assert
        XCTAssertEqual(result.entries.last?.date, PrayerFixtures.date(2, 20, 15))
        XCTAssertEqual(result.entries.last?.kind, .stale)
        XCTAssertNil(result.reloadDate)
    }

    func test_make_should_beOneStaleEntry_when_scheduleIsOld() {
        // Arrange
        let now = PrayerFixtures.date(9, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .schedule(schedule), now: now)

        // Assert
        XCTAssertEqual(result.entries.map(\.kind), [.stale])
        XCTAssertNil(result.reloadDate)
    }

    func test_dayTimes_should_listTodaysFivePrayers_withTheNextMarked() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let times = WatchPrayerTimeline.make(for: .schedule(schedule), now: now).entries[0].dayTimes

        // Assert
        XCTAssertEqual(times.map(\.prayer), Prayer.obligatory)
        XCTAssertEqual(times.first?.date, PrayerFixtures.date(2, 5, 41))
        XCTAssertEqual(times.last?.date, PrayerFixtures.date(2, 20, 15))
        XCTAssertEqual(times.filter(\.isNext).map(\.prayer), [.dhuhr])
    }

    func test_dayTimes_should_listTomorrow_when_ishaHasBegun() {
        // Arrange
        let now = PrayerFixtures.date(2, 21)

        // Act
        let times = WatchPrayerTimeline.make(for: .schedule(schedule), now: now).entries[0].dayTimes

        // Assert
        XCTAssertEqual(times.first?.date, PrayerFixtures.date(3, 5, 41))
        XCTAssertEqual(times.filter(\.isNext).map(\.prayer), [.fajr])
    }

    func test_dayTimes_should_leaveOutIsrakAndDhuha_when_theyAreShown() {
        // Arrange
        let shown = PrayerFixtures.schedule(days: 1...5)
        let now = PrayerFixtures.date(2, 6)

        // Act
        let times = WatchPrayerTimeline.make(for: .schedule(shown), now: now).entries[0].dayTimes

        // Assert: the complication's next is Israk, but Dhuhr is the next of the five.
        XCTAssertEqual(times.map(\.prayer), Prayer.obligatory)
        XCTAssertEqual(times.filter(\.isNext).map(\.prayer), [.dhuhr])
    }

    func test_dayTimes_should_beEmpty_when_stale() {
        // Arrange
        let now = PrayerFixtures.date(9, 10)

        // Act
        let times = WatchPrayerTimeline.make(for: .schedule(schedule), now: now).entries[0].dayTimes

        // Assert
        XCTAssertTrue(times.isEmpty)
    }

    func test_make_should_showSetup_when_nothingSynced() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .notSynced, now: now)

        // Assert
        XCTAssertEqual(result.entries.map(\.kind), [.notSynced])
        XCTAssertNil(result.reloadDate)
    }

    func test_make_should_showSetup_when_noPlace() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .noPlace, now: now)

        // Assert
        XCTAssertEqual(result.entries.map(\.kind), [.noPlace])
        XCTAssertNil(result.entries.first?.schedule)
    }

    func test_make_should_showOff_when_featureIsOff() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let result = WatchPrayerTimeline.make(for: .off, now: now)

        // Assert
        XCTAssertEqual(result.entries.map(\.kind), [.off])
        XCTAssertNil(result.entries.first?.interval)
        XCTAssertNil(result.reloadDate)
    }
}
