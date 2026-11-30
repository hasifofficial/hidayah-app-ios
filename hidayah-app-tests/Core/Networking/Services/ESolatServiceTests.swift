//
//  ESolatServiceTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class ESolatServiceTests: XCTestCase {
    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
    }

    override func tearDown() {
        StubURLProtocol.reset()
        super.tearDown()
    }

    private func json(_ date: String, fajr: String = "05:52:00") -> String {
        """
        {"prayerTime":[{"hijri":"1448-06-20","date":"\(date)","day":"Monday","imsak":"05:42:00",
        "fajr":"\(fajr)","syuruk":"07:02:00","dhuha":"07:27:00","dhuhr":"13:05:00","asr":"16:27:00",
        "maghrib":"19:02:00","isha":"20:16:00"}],"status":"OK!","zone":"WLY01"}
        """
    }

    private func get() async throws -> ESolatResponse {
        try await ESolatService(
            apiClientService: APIClientService(session: StubURLProtocol.makeSession())
        ).getPrayerTimes(zone: "WLY01", startDate: "2026-12-01", endDate: "2026-12-31")
    }

    func test_getPrayerTimes_should_postTheRangeAsAForm() async throws {
        // Arrange
        StubURLProtocol.respond(json: json("30-Nov-2026"))

        // Act
        _ = try await get()

        // Assert
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/x-www-form-urlencoded")
        let url = try XCTUnwrap(request.url?.absoluteString)
        XCTAssertTrue(url.hasPrefix("https://www.e-solat.gov.my/index.php?r=esolatApi/takwimsolat"), url)
        XCTAssertTrue(url.contains("period=duration"))
        XCTAssertTrue(url.contains("zone=WLY01"))
    }

    func test_days_should_readMalaysianTimes() async throws {
        // Arrange
        StubURLProtocol.respond(json: json("30-Nov-2026"))

        // Act
        let day = try await get().days.first

        // Assert
        XCTAssertEqual(day?.dayKey, "2026-11-30")
        XCTAssertEqual(day?.fajr, PrayerFixtures.date(30, 5, 52, month: 11))
        XCTAssertEqual(day?.time(.dhuha), PrayerFixtures.date(30, 7, 27, month: 11))
    }

    func test_days_should_readEveryMalayMonth() async throws {
        // Arrange
        let months = ["Jan", "Feb", "Mac", "Apr", "Mei", "Jun", "Jul", "Ogo", "Sep", "Okt", "Nov", "Dis"]
        var keys: [String] = []

        // Act
        for month in months {
            StubURLProtocol.respond(json: json("05-\(month)-2026"))
            keys += try await get().days.map(\.dayKey)
        }

        // Assert
        XCTAssertEqual(keys, (1...12).map { String(format: "2026-%02d-05", $0) })
    }

    func test_days_should_dropUnreadableDays() async throws {
        // Arrange
        StubURLProtocol.respond(json: json("30-Nov-2026", fajr: "-"))

        // Act
        let days = try await get().days

        // Assert
        XCTAssertTrue(days.isEmpty)
    }

    func test_getPrayerTimes_should_throw_when_zoneHasNoRecord() async {
        // Arrange
        StubURLProtocol.respond(
            json: #"{"prayerTime":{"data":["No data available"]},"status":"NO_RECORD!"}"#
        )

        // Act & Assert
        do {
            _ = try await get()
            XCTFail("Expected an error")
        } catch {}
    }
}
