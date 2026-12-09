//
//  PrayerTimetableLoaderTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class PrayerTimetableLoaderTests: XCTestCase {
    private let aladhan = FakePrayerTimesService()
    private let eSolat = FakeESolatService()
    private let hosted = FakeHostedTimetableService()

    private func load(
        days: Int = 10,
        from day: Int = 1,
        asr: AsrMethod = .standard
    ) async throws -> PrayerTimetableLoader.Result {
        try await PrayerTimetableLoader(aladhan: aladhan, eSolat: eSolat, hosted: hosted).load(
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

    // MARK: - MUIS and Kemenag

    private func loadHosted(
        _ place: PrayerPlace,
        methodID: Int? = nil,
        kemenagCity: String? = nil,
        days: Int = 10,
        from day: Int = 1
    ) async throws -> PrayerTimetableLoader.Result {
        try await PrayerTimetableLoader(aladhan: aladhan, eSolat: eSolat, hosted: hosted).load(
            basis: .init(
                latitude: place.latitude,
                longitude: place.longitude,
                timeZoneID: place.timeZoneID,
                methodID: methodID,
                asrMethod: .standard,
                highLatitudeRule: .angleBased,
                kemenagCity: kemenagCity
            ),
            from: PrayerFixtures.date(day, 10),
            days: days
        )
    }

    func test_load_should_useMUISsTimetable_when_inSingapore() async throws {
        // Arrange
        hosted.isOnline = true

        // Act
        let result = try await loadHosted(PrayerFixtures.singapore)

        // Assert
        XCTAssertEqual(hosted.requests.map(\.timetable), [.singapore])
        XCTAssertEqual(hosted.requests.map(\.year), [2026])
        XCTAssertEqual(result.source, .muis)
        XCTAssertEqual(result.methodName, "Majlis Ugama Islam Singapura")
        XCTAssertFalse(result.isFallback)
        XCTAssertEqual(result.days.map(\.dayKey).first, "2026-12-01")
        XCTAssertEqual(result.days.count, 10)
        XCTAssertEqual(result.days.first?.maghrib, PrayerFixtures.date(1, 19, 10))
        XCTAssertTrue(aladhan.queries.isEmpty)
    }

    func test_load_should_useTheKemenagCitysTimetable_when_inIndonesia() async throws {
        // Arrange
        hosted.isOnline = true

        // Act
        let result = try await loadHosted(PrayerFixtures.jakarta, kemenagCity: "dki-jakarta/kota-jakarta")

        // Assert
        XCTAssertEqual(hosted.requests.map(\.timetable), [.indonesia(city: "dki-jakarta/kota-jakarta")])
        XCTAssertEqual(result.source, .kemenag)
        XCTAssertEqual(result.methodName, "Kementerian Agama Republik Indonesia")
        XCTAssertNotNil(result.days.first?.dhuha)
        XCTAssertTrue(aladhan.queries.isEmpty)
    }

    func test_load_should_fallBackToAladhansMethodForTheCountry_when_theServerFails() async throws {
        // Arrange & Act
        let result = try await loadHosted(PrayerFixtures.singapore)

        // Assert
        XCTAssertEqual(result.source, .aladhan)
        XCTAssertTrue(result.isFallback)
        XCTAssertEqual(result.methodName, "Majlis Ugama Islam Singapura")
        let method = aladhan.queries.first?.queryItems.first { $0.name == "method" }?.value
        XCTAssertEqual(method, "11")
    }

    func test_load_should_fillNextYearFromAladhan_when_itIsNotUpYet() async throws {
        // Arrange: the server has 2026 only.
        hosted.isOnline = true

        // Act
        let result = try await loadHosted(PrayerFixtures.singapore, days: 10, from: 27)

        // Assert
        XCTAssertEqual(hosted.requests.map(\.year), [2026, 2027])
        XCTAssertEqual(result.source, .muis)
        XCTAssertTrue(result.isFallback)
        XCTAssertEqual(result.days.first { $0.dayKey == "2026-12-31" }?.source, .muis)
        XCTAssertEqual(aladhan.queries.count, 1, "Aladhan fills in")
    }

    func test_load_should_stillUseNextYear_when_thisYearIsNotUp() async throws {
        // Arrange: the server has 2027 only.
        hosted.isOnline = true
        hosted.years = [2027]

        // Act
        let result = try await loadHosted(PrayerFixtures.singapore, days: 10, from: 27)

        // Assert
        XCTAssertEqual(hosted.requests.map(\.year), [2026, 2027])
        XCTAssertEqual(result.source, .muis)
        XCTAssertTrue(result.isFallback)
        XCTAssertNil(result.days.first { $0.dayKey == "2026-12-31" }?.source, "Aladhan fills 2026")
        XCTAssertEqual(aladhan.queries.count, 1)
    }

    func test_load_should_useAladhan_when_MUISIsChosenOutsideSingapore() async throws {
        // Arrange
        hosted.isOnline = true

        // Act
        let result = try await loadHosted(PrayerFixtures.london, methodID: 11)

        // Assert
        XCTAssertTrue(hosted.requests.isEmpty)
        XCTAssertEqual(result.source, .aladhan)
        XCTAssertFalse(result.isFallback)
    }

    func test_load_should_useAladhan_when_noKemenagCityIsNearby() async throws {
        // Arrange
        hosted.isOnline = true

        // Act
        let result = try await loadHosted(PrayerFixtures.jakarta, kemenagCity: nil)

        // Assert
        XCTAssertTrue(hosted.requests.isEmpty)
        XCTAssertEqual(result.source, .aladhan)
    }

    func test_rangesByYear_should_splitInThePlacesTimeZone() {
        // Arrange: 23:30 on 31 December in Kuala Lumpur is 22:30 in Jakarta
        // but already 1 January in Tokyo.
        let start = PrayerFixtures.date(31, 23, 30)

        // Act
        let jakarta = PrayerTimetableLoader.rangesByYear(from: start, days: 2, timeZoneID: "Asia/Jakarta")
        let tokyo = PrayerTimetableLoader.rangesByYear(from: start, days: 2, timeZoneID: "Asia/Tokyo")

        // Assert
        XCTAssertEqual(jakarta.map(\.start), ["2026-12-31", "2027-01-01"])
        XCTAssertEqual(tokyo.map(\.start), ["2027-01-01"])
    }
}
