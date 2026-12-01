//
//  PrayerTimesResponseTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class PrayerTimesResponseTests: XCTestCase {
    private func decode(_ days: [String]) throws -> PrayerTimesResponse {
        try JSONDecoder().decode(
            PrayerTimesResponse.self,
            from: Data(PrayerFixtures.calendarJSON(days).utf8)
        )
    }

    func test_days_should_readISOTimes() throws {
        // Arrange
        let sut = try decode([PrayerFixtures.dayJSON(2)])

        // Act
        let days = sut.days

        // Assert
        XCTAssertEqual(days, [PrayerFixtures.day(2)])
        XCTAssertEqual(sut.methodName, "JAKIM")
    }

    func test_days_should_moveIshaToTheNextDay_when_afterMidnight() throws {
        // Arrange
        let sut = try decode([PrayerFixtures.dayJSON(2, isha: "00:30")])

        // Act
        let isha = sut.days.first?.isha

        // Assert
        XCTAssertEqual(isha, PrayerFixtures.date(3, 0, 30))
    }

    func test_days_should_dropDaysWhoseTimesMakeNoSense() throws {
        // Arrange: as the API answers where the sun doesn't rise.
        let sut = try decode([
            PrayerFixtures.dayJSON(2, sunrise: "13:02"),
            PrayerFixtures.dayJSON(3)
        ])

        // Act
        let keys = sut.days.map(\.dayKey)

        // Assert
        XCTAssertEqual(keys, ["2026-12-03"])
    }

    func test_days_should_dropUnreadableTimes() throws {
        // Arrange
        let sut = try decode([PrayerFixtures.dayJSON(2, fajr: "soon")])

        // Act
        let days = sut.days

        // Assert
        XCTAssertTrue(days.isEmpty)
    }
}
