//
//  PrayerTimetableLoaderTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class PrayerTimetableLoaderTests: XCTestCase {
    private let aladhan = FakePrayerTimesService()
    private let eSolat = FakeESolatService()

    private func load(
        days: Int = 10,
        from day: Int = 1,
        asr: AsrMethod = .standard
    ) async throws -> PrayerTimetableLoader.Result {
        try await PrayerTimetableLoader(aladhan: aladhan, eSolat: eSolat).load(
            basis: .init(
                latitude: 3.14,
                longitude: 101.69,
                timeZoneID: "Asia/Kuala_Lumpur",
                methodID: nil,
                asrMethod: asr,
                highLatitudeRule: .angleBased,
                jakimZone: "WLY01"
            ),
            from: PrayerFixtures.date(day, 10),
            days: days
        )
    }

    func test_load_should_useOnlyESolat_when_itHasEveryDay() async throws {
        // Arrange
        eSolat.isOnline = true

        // Act
        let result = try await load()

        // Assert
        XCTAssertEqual(result.source, .eSolat)
        XCTAssertFalse(result.isFallback)
        XCTAssertEqual(result.days.count, 10)
        XCTAssertEqual(result.days.first?.fajr, PrayerFixtures.date(1, 5, 53))
        XCTAssertTrue(aladhan.queries.isEmpty)
    }

    func test_load_should_fallBackToAladhan_when_eSolatFails() async throws {
        // Arrange & Act
        let result = try await load()

        // Assert
        XCTAssertEqual(result.source, .aladhan)
        XCTAssertTrue(result.isFallback)
        XCTAssertEqual(result.days.first, PrayerFixtures.day(1))
    }

    func test_load_should_fillMissingDaysFromAladhan() async throws {
        // Arrange: e-Solat has no days in 2027 yet.
        eSolat.isOnline = true

        // Act
        let result = try await load(days: 10, from: 27)

        // Assert
        XCTAssertEqual(eSolat.requests.map(\.start), ["2026-12-27", "2027-01-01"])
        XCTAssertEqual(eSolat.requests.map(\.end), ["2026-12-31", "2027-01-05"])
        XCTAssertTrue(result.isFallback)
        XCTAssertEqual(result.days.first { $0.dayKey == "2026-12-31" }?.maghrib, PrayerFixtures.date(31, 19, 3))
        XCTAssertNotNil(result.days.first { $0.dayKey == "2026-12-01" }, "Aladhan's day fills in")
    }

    func test_load_should_notHurry_when_enoughOfficialDaysAreInHand() async throws {
        // Arrange: 17 days of December, then nothing for 2027.
        eSolat.isOnline = true

        // Act
        let result = try await load(days: 30, from: 15)

        // Assert
        XCTAssertFalse(result.isFallback)
        XCTAssertEqual(result.source, .eSolat)
    }

    func test_load_should_takeOnlyAsrFromAladhan_when_hanafi() async throws {
        // Arrange
        eSolat.isOnline = true

        // Act
        let day = try await load(asr: .hanafi).days.first { $0.dayKey == "2026-12-02" }

        // Assert
        XCTAssertEqual(day?.asr, PrayerFixtures.date(2, 16, 26))
        XCTAssertEqual(day?.maghrib, PrayerFixtures.date(2, 19, 3))
    }

    func test_rangesByYear_should_stayWhole_within_aYear() {
        // Arrange & Act
        let ranges = PrayerTimetableLoader.rangesByYear(from: PrayerFixtures.date(1, 10), days: 31)

        // Assert
        XCTAssertEqual(ranges.map(\.start), ["2026-12-01"])
        XCTAssertEqual(ranges.map(\.end), ["2026-12-31"])
    }
}
