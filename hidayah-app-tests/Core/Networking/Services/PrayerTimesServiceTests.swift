//
//  PrayerTimesServiceTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class PrayerTimesServiceTests: XCTestCase {
    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
    }

    override func tearDown() {
        StubURLProtocol.reset()
        super.tearDown()
    }

    private func makeSUT() -> PrayerTimesService {
        PrayerTimesService(apiClientService: APIClientService(session: StubURLProtocol.makeSession()))
    }

    private func makeQuery(methodID: Int? = 3, timeZoneID: String = "Europe/London") -> PrayerTimesQuery {
        PrayerTimesQuery(
            basis: .init(
                latitude: 3.14,
                longitude: 101.69,
                timeZoneID: timeZoneID,
                methodID: methodID,
                asrMethod: .hanafi,
                highLatitudeRule: .angleBased
            ),
            from: PrayerFixtures.date(1, 10),
            days: 45
        )
    }

    private func requestedURL() throws -> URLComponents {
        let url = try XCTUnwrap(StubURLProtocol.requests.first?.url)
        return try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
    }

    func test_getCalendar_should_askAladhanForTheRange() async throws {
        // Arrange
        StubURLProtocol.respond(json: PrayerFixtures.calendarJSON([PrayerFixtures.dayJSON(1)]))

        // Act
        let response = try await makeSUT().getCalendar(makeQuery())

        // Assert
        let url = try requestedURL()
        XCTAssertEqual(url.host, "api.aladhan.com")
        XCTAssertEqual(url.path, "/v1/calendar/from/01-12-2026/to/14-01-2027")
        let values = Dictionary(uniqueKeysWithValues: (url.queryItems ?? []).map { ($0.name, $0.value) })
        XCTAssertEqual(values, [
            "latitude": "3.14",
            "longitude": "101.69",
            "timezonestring": "Europe/London",
            "school": "1",
            "latitudeAdjustmentMethod": "3",
            "iso8601": "true",
            "method": "3"
        ])
        XCTAssertEqual(response.days, [PrayerFixtures.day(1)])
    }

    func test_getCalendar_should_leaveTheMethodOut_when_automatic() async throws {
        // Arrange
        StubURLProtocol.respond(json: PrayerFixtures.calendarJSON([]))

        // Act
        _ = try await makeSUT().getCalendar(makeQuery(methodID: nil))

        // Assert
        let items = try XCTUnwrap(requestedURL().queryItems)
        XCTAssertFalse(items.contains { $0.name == "method" })
    }

    func test_queryItems_should_askForJAKIMsCurrentAngles() {
        // Arrange
        let queries = [
            makeQuery(methodID: 17),
            makeQuery(methodID: nil, timeZoneID: "Asia/Kuala_Lumpur"),
            makeQuery(methodID: nil, timeZoneID: "Asia/Kuching")
        ]

        // Act
        let settings = queries.map { query in
            query.queryItems.filter { $0.name.hasPrefix("method") }.map { $0.value }
        }

        // Assert
        XCTAssertEqual(settings, Array(repeating: ["99", "18,null,18"], count: 3))
    }

    func test_queryItems_should_keepAnotherMethodChosenInMalaysia() {
        // Arrange
        let query = makeQuery(methodID: 3, timeZoneID: "Asia/Kuala_Lumpur")

        // Act
        let method = query.queryItems.first { $0.name == "method" }?.value

        // Assert
        XCTAssertEqual(method, "3")
    }

    func test_queryItems_should_askForTheCountrysAuthority_when_automaticInSingaporeOrIndonesia() {
        // Arrange
        let singapore = makeQuery(methodID: nil, timeZoneID: "Asia/Singapore")
        let indonesia = makeQuery(methodID: nil, timeZoneID: "Asia/Makassar")

        // Act
        let methods = [singapore, indonesia].map { query in
            query.queryItems.first { $0.name == "method" }?.value
        }

        // Assert
        XCTAssertEqual(methods, ["11", "20"])
    }

    func test_authority_should_followTheCountry_when_automatic() {
        // Arrange
        let zones = ["Asia/Kuching", "Asia/Singapore", "Asia/Jayapura", "Europe/London"]

        // Act
        let authorities = zones.map { makeQuery(methodID: nil, timeZoneID: $0).basis.authority }

        // Assert
        XCTAssertEqual(authorities, [.jakim, .muis, .kemenag, nil])
    }

    func test_authority_should_followTheChosenMethod_anywhere() {
        // Arrange
        let methods = [17, 11, 20, 3]

        // Act
        let authorities = methods.map { makeQuery(methodID: $0, timeZoneID: "Asia/Singapore").basis.authority }

        // Assert
        XCTAssertEqual(authorities, [.jakim, .muis, .kemenag, nil])
    }

    func test_getCalendar_should_throw_when_serverFails() async {
        // Arrange
        StubURLProtocol.respond(status: 503, json: "{}")

        // Act & Assert
        do {
            _ = try await makeSUT().getCalendar(makeQuery())
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? RequestError, .unexpectedStatusCode)
        }
    }
}
