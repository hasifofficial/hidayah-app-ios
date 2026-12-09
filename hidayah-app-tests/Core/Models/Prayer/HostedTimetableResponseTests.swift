//
//  HostedTimetableResponseTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class HostedTimetableResponseTests: XCTestCase {
    private let jakarta = TimeZone(identifier: "Asia/Jakarta")!

    private func decode(_ json: String) throws -> HostedTimetableResponse {
        try JSONDecoder().decode(HostedTimetableResponse.self, from: Data(json.utf8))
    }

    private func json(format: Int = 1, isha: String = "19:29") -> String {
        """
        {"format":\(format),"country":"ID","authority":"Kemenag","source":"https://example.com",
        "place":{"id":"dki-jakarta/kota-jakarta","name":"Kota Jakarta","officialName":"KOTA JAKARTA",
        "province":"DKI Jakarta","timeZone":"Asia/Jakarta","latitude":-6.1701,"longitude":106.831},
        "year":2027,"generatedAt":"2026-12-09T08:00:00Z",
        "days":[{"date":"2027-01-01","imsak":"04:09","fajr":"04:19","sunrise":"05:38","dhuha":"06:07",
        "dhuhr":"11:59","asr":"15:25","maghrib":"18:13","isha":"\(isha)"}]}
        """
    }

    private func date(_ hour: Int, _ minute: Int) -> Date {
        PrayerSchedule.calendar(in: jakarta).date(
            from: DateComponents(year: 2027, month: 1, day: 1, hour: hour, minute: minute)
        )!
    }

    func test_days_should_readTheTimesInThePlacesTimeZone() throws {
        // Arrange
        let response = try decode(json())

        // Act
        let days = response.days(source: .kemenag)

        // Assert
        XCTAssertEqual(days.count, 1)
        XCTAssertEqual(days.first?.dayKey, "2027-01-01")
        XCTAssertEqual(days.first?.fajr, date(4, 19))
        XCTAssertEqual(days.first?.maghrib, date(18, 13))
        XCTAssertEqual(days.first?.isha, date(19, 29))
        XCTAssertEqual(days.first?.source, .kemenag)
    }

    func test_days_should_keepDhuha_when_theSourceGivesIt() throws {
        // Arrange
        let response = try decode(json())

        // Act
        let day = response.days(source: .kemenag).first

        // Assert
        XCTAssertEqual(day?.dhuha, date(6, 7))
        XCTAssertEqual(day?.time(.dhuha), date(6, 7))
    }

    func test_days_should_dropADay_when_itsTimesAreOutOfOrder() throws {
        // Arrange
        let response = try decode(json(isha: "17:00"))

        // Act
        let days = response.days(source: .kemenag)

        // Assert
        XCTAssertTrue(days.isEmpty)
    }

    func test_days_should_beEmpty_when_theFormatIsNewerThanThisBuild() throws {
        // Arrange
        let response = try decode(json(format: 2))

        // Act
        let days = response.days(source: .kemenag)

        // Assert
        XCTAssertTrue(days.isEmpty)
    }
}
