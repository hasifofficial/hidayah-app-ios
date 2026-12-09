//
//  KemenagCityTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class KemenagCityTests: XCTestCase {
    private let cities = [
        KemenagCity(
            id: "dki-jakarta/kota-jakarta",
            name: "Kota Jakarta",
            province: "DKI Jakarta",
            timeZone: "Asia/Jakarta",
            latitude: -6.1701,
            longitude: 106.831
        ),
        KemenagCity(
            id: "jawa-barat/kota-bandung",
            name: "Kota Bandung",
            province: "Jawa Barat",
            timeZone: "Asia/Jakarta",
            latitude: -6.9175,
            longitude: 107.6191
        )
    ]

    func test_nearest_should_pickTheCityWithTheClosestSeat() {
        // Arrange: Cimahi, just west of Bandung.
        let latitude = -6.87
        let longitude = 107.54

        // Act
        let city = KemenagCity.nearest(latitude: latitude, longitude: longitude, in: cities)

        // Assert
        XCTAssertEqual(city?.id, "jawa-barat/kota-bandung")
    }

    func test_nearest_should_beNil_when_farFromEverySeat() {
        // Arrange: Kuala Lumpur.
        let latitude = 3.139
        let longitude = 101.687

        // Act
        let city = KemenagCity.nearest(latitude: latitude, longitude: longitude, in: cities)

        // Assert
        XCTAssertNil(city)
    }

    func test_covers_should_matchIndonesiasTimeZonesOnly() {
        // Arrange
        let indonesian = ["Asia/Jakarta", "Asia/Pontianak", "Asia/Makassar", "Asia/Jayapura"]
        let others = ["Asia/Kuala_Lumpur", "Asia/Singapore", "Asia/Dili"]

        // Act
        let covered = (indonesian + others).filter(KemenagCity.covers)

        // Assert
        XCTAssertEqual(covered, indonesian)
    }

    func test_all_should_loadTheBundledCities() {
        // Arrange & Act
        let all = KemenagCity.all

        // Assert
        XCTAssertGreaterThan(all.count, 500)
        XCTAssertEqual(Set(all.map(\.id)).count, all.count, "ids are unique")
        XCTAssertEqual(KemenagCity.city("dki-jakarta/kota-jakarta")?.name, "Kota Jakarta")
        XCTAssertTrue(all.allSatisfy { KemenagCity.covers(timeZoneID: $0.timeZone) })
    }
}
