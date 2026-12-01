//
//  JakimZoneTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class JakimZoneTests: XCTestCase {
    func test_all_should_haveEveryZoneOnce() {
        // Arrange & Act
        let ids = JakimZone.all.map(\.id)

        // Assert
        XCTAssertEqual(ids.count, 60)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertEqual(JakimZone.all.filter { $0.points.isEmpty }.map(\.id), ["SWK09"])
    }

    func test_nearest_should_findMajorTowns() {
        // Arrange
        let towns: [(Double, Double, String)] = [
            (3.14, 101.69, "WLY01"), (3.07, 101.52, "SGR01"), (3.04, 101.45, "SGR03"),
            (5.41, 100.33, "PNG01"), (4.60, 101.08, "PRK02"), (1.49, 103.74, "JHR02"),
            (2.20, 102.25, "MLK01"), (2.73, 101.94, "NGS03"), (3.81, 103.33, "PHG02"),
            (5.33, 103.13, "TRG01"), (6.13, 102.24, "KTN01"), (6.12, 100.37, "KDH01"),
            (6.35, 99.80, "KDH06"), (6.44, 100.20, "PLS01"), (1.55, 110.35, "SWK08"),
            (2.29, 111.83, "SWK04"), (4.40, 113.99, "SWK02"), (5.98, 116.07, "SBH07"),
            (5.84, 118.06, "SBH01"), (4.25, 117.89, "SBH04"), (5.30, 115.23, "WLY02")
        ]

        // Act
        let wrong = towns.filter { JakimZone.nearest(latitude: $0.0, longitude: $0.1)?.id != $0.2 }

        // Assert
        XCTAssertTrue(wrong.isEmpty, "\(wrong)")
    }

    func test_nearest_should_preferAMountainZoneOnlyOnTheMountain() {
        // Arrange & Act
        let top = JakimZone.nearest(latitude: 3.42, longitude: 101.79)
        let below = JakimZone.nearest(latitude: 3.52, longitude: 101.91)

        // Assert
        XCTAssertEqual(top?.id, "PHG06")
        XCTAssertEqual(below?.id, "PHG04")
    }

    func test_nearest_should_beNil_when_farFromMalaysia() {
        // Arrange & Act
        let zone = JakimZone.nearest(latitude: 51.5, longitude: -0.12)

        // Assert
        XCTAssertNil(zone)
    }
}
