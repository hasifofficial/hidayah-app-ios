//
//  PrayerScheduleTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class PrayerScheduleTests: XCTestCase {
    private let sut = PrayerFixtures.schedule()

    func test_next_should_skipSunrise() {
        // Arrange
        let afterFajr = PrayerFixtures.date(2, 6)

        // Act
        let next = sut.next(after: afterFajr)

        // Assert
        XCTAssertEqual(next, PrayerMoment(prayer: .dhuhr, date: PrayerFixtures.date(2, 13, 2)))
    }

    func test_next_should_beTomorrowsFajr_when_ishaHasBegun() {
        // Arrange
        let night = PrayerFixtures.date(2, 23)

        // Act
        let next = sut.next(after: night)

        // Assert
        XCTAssertEqual(next, PrayerMoment(prayer: .fajr, date: PrayerFixtures.date(3, 5, 41)))
    }

    func test_next_should_moveOn_when_prayerBegins() {
        // Arrange
        let atAsr = PrayerFixtures.date(2, 16, 26)

        // Act
        let next = sut.next(after: atAsr)

        // Assert
        XCTAssertEqual(next?.prayer, .maghrib)
    }

    func test_next_should_beNil_when_daysRunOut() {
        // Arrange
        let sut = PrayerFixtures.schedule(days: 1...1)

        // Act
        let next = sut.next(after: PrayerFixtures.date(1, 21))

        // Assert
        XCTAssertNil(next)
    }

    func test_current_should_beLastNightsIsha_when_beforeFajr() {
        // Arrange
        let early = PrayerFixtures.date(3, 3)

        // Act
        let current = sut.current(at: early)

        // Assert
        XCTAssertEqual(current, PrayerMoment(prayer: .isha, date: PrayerFixtures.date(2, 20, 15)))
    }

    func test_dayAt_should_useThePlacesTimeZone() {
        // Arrange: 23:30 in Kuala Lumpur is still the 2nd there.
        let date = PrayerFixtures.date(2, 23, 30)

        // Act
        let day = sut.day(at: date)

        // Assert
        XCTAssertEqual(day?.dayKey, "2026-12-02")
    }

    func test_window_should_startYesterday() {
        // Arrange
        let now = PrayerFixtures.date(5, 9)

        // Act
        let window = sut.window(from: now, days: 3)

        // Assert
        XCTAssertEqual(window.days.map(\.dayKey), ["2026-12-04", "2026-12-05", "2026-12-06"])
    }

    func test_adjusted_should_moveOnlyTheGivenTimes() {
        // Arrange
        let day = PrayerFixtures.day(2)

        // Act
        let adjusted = day.adjusted(by: [.fajr: 3, .isha: -2])

        // Assert
        XCTAssertEqual(adjusted.fajr, PrayerFixtures.date(2, 5, 44))
        XCTAssertEqual(adjusted.isha, PrayerFixtures.date(2, 20, 13))
        XCTAssertEqual(adjusted.dhuhr, day.dhuhr)
    }

    func test_israkAndDhuha_should_followSunrise() {
        // Arrange
        let day = PrayerFixtures.day(2)

        // Act
        let israk = day.time(.israk)
        let dhuha = day.time(.dhuha)

        // Assert
        XCTAssertEqual(israk, PrayerFixtures.date(2, 7, 18))
        XCTAssertEqual(dhuha, PrayerFixtures.date(2, 7, 28))
        XCTAssertEqual(sut.current(at: PrayerFixtures.date(2, 8))?.prayer, .dhuha)
    }

    func test_adjusted_should_moveIsrakAndDhuhaWithSunriseAndOnTheirOwn() {
        // Arrange
        let day = PrayerFixtures.day(2)

        // Act
        let adjusted = day.adjusted(by: [.sunrise: 2, .dhuha: 5])

        // Assert
        XCTAssertEqual(adjusted.time(.israk), PrayerFixtures.date(2, 7, 20))
        XCTAssertEqual(adjusted.time(.dhuha), PrayerFixtures.date(2, 7, 35))
    }

    func test_timeText_should_useThePlacesTimeZone() {
        // Arrange
        let locale = Locale(identifier: "en_GB")

        // Act
        let text = sut.timeText(PrayerFixtures.date(2, 16, 26), locale: locale)

        // Assert
        XCTAssertEqual(text, "16:26")
    }

    func test_compactTimeText_should_leaveOutTheDayPeriod() {
        // Arrange
        let locale = Locale(identifier: "en_US")

        // Act
        let text = sut.compactTimeText(PrayerFixtures.date(2, 16, 26), locale: locale)

        // Assert
        XCTAssertEqual(text, "4:26")
    }

    func test_sample_should_coverNow() {
        // Arrange
        let now = Date()

        // Act
        let sample = PrayerSchedule.sample(on: now)

        // Assert
        XCTAssertNotNil(sample.day(at: now))
        XCTAssertNotNil(sample.next(after: now))
    }

    func test_website_should_pointAtEachAuthority() {
        // Arrange
        let sources: [PrayerTimesSource] = [.aladhan, .eSolat, .muis, .kemenag]

        // Act
        let hosts = sources.map { $0.website.host }

        // Assert
        XCTAssertEqual(hosts, [
            "aladhan.com",
            "www.e-solat.gov.my",
            "www.muis.gov.sg",
            "bimasislam.kemenag.go.id",
        ])
    }
}
