//
//  JakimZoneTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class JakimZoneTests: XCTestCase {
    func test_all_should_haveEveryZoneOnce() {
        // Arrange & Act
        let ids = JakimZoneList.bundled.zones.map(\.id)

        // Assert
        XCTAssertEqual(ids.count, 69)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertTrue(JakimZoneList.bundled.zones.allSatisfy { !$0.points.isEmpty })
    }

    func test_nearest_should_findMajorTowns() {
        // Arrange
        let towns: [(Double, Double, String)] = [
            (3.14, 101.69, "WLY01"), (3.07, 101.52, "SGR03"), (3.04, 101.45, "SGR08"),
            (5.41, 100.33, "PNG01"), (4.60, 101.08, "PRK02"), (1.49, 103.74, "JHR02"),
            (2.20, 102.25, "MLK01"), (2.73, 101.94, "NGS03"), (3.81, 103.33, "PHG02"),
            (5.33, 103.13, "TRG01"), (6.13, 102.24, "KTN01"), (6.12, 100.37, "KDH01"),
            (6.35, 99.80, "KDH06"), (6.44, 100.20, "PLS01"), (1.55, 110.35, "SWK12"),
            (2.29, 111.83, "SWK08"), (4.40, 113.99, "SWK05"), (5.98, 116.07, "SBH07"),
            (5.84, 118.06, "SBH01"), (4.25, 117.89, "SBH04"), (5.30, 115.23, "WLY02"),
            (3.56, 101.66, "SGR01"), (3.25, 101.65, "SGR02"), (2.99, 101.79, "SGR04"), (2.92, 101.65, "SGR05"),
            (3.77, 100.99, "SGR06"), (3.34, 101.25, "SGR07"), (2.81, 101.50, "SGR09"), (3.74, 115.45, "SWK01"),
            (4.95, 115.52, "SWK02"), (4.75, 115.00, "SWK03"), (2.70, 113.78, "SWK04"), (3.17, 113.04, "SWK06"),
            (2.02, 112.94, "SWK07"), (2.13, 111.52, "SWK09"), (1.24, 111.46, "SWK10"), (1.46, 110.50, "SWK11"),
            (5.45, 119.12, "SBH03")
        ]

        // Act
        let wrong = towns.filter { JakimZoneList.bundled.nearest(latitude: $0.0, longitude: $0.1)?.id != $0.2 }

        // Assert
        XCTAssertTrue(wrong.isEmpty, "\(wrong)")
    }

    func test_nearest_should_preferAMountainZoneOnlyOnTheMountain() {
        // Arrange & Act
        let top = JakimZoneList.bundled.nearest(latitude: 3.42, longitude: 101.79)
        let below = JakimZoneList.bundled.nearest(latitude: 3.52, longitude: 101.91)

        // Assert
        XCTAssertEqual(top?.id, "PHG06")
        XCTAssertEqual(below?.id, "PHG04")
    }

    func test_current_should_moveAReassignedCode() {
        // Arrange
        let old = ["SWK05", "SWK06", "SWK07", "SWK08", "WLY01", "SWK09"]

        // Act
        let new = old.map { JakimZoneList.bundled.current($0, from: 1, near: nil) }

        // Assert
        XCTAssertEqual(new, ["SWK09", "SWK10", "SWK11", "SWK12", "WLY01", nil])
    }

    func test_current_should_pickThePartNearestThePlace_when_aZoneWasSplit() {
        // Arrange
        func place(_ latitude: Double, _ longitude: Double) -> PrayerPlace {
            PrayerPlace(name: "X", latitude: latitude, longitude: longitude, timeZoneID: "Asia/Kuala_Lumpur")
        }

        // Act & Assert
        XCTAssertEqual(JakimZoneList.bundled.current("SGR01", from: 1, near: place(2.99, 101.79)), "SGR04")
        XCTAssertEqual(JakimZoneList.bundled.current("SGR03", from: 1, near: place(2.81, 101.5)), "SGR09")
        XCTAssertEqual(JakimZoneList.bundled.current("SWK04", from: 1, near: place(2.02, 112.94)), "SWK07")
        XCTAssertEqual(JakimZoneList.bundled.current("SWK03", from: 1, near: nil), "SWK06")
    }

    func test_bundled_should_haveReplacementsThatExist() {
        // Arrange
        let sut = JakimZoneList.bundled

        // Act
        let ids = sut.replacements.values.flatMap(\.values).flatMap { $0 }

        // Assert
        XCTAssertTrue(sut.isUsable)
        XCTAssertFalse(ids.isEmpty)
        XCTAssertTrue(ids.allSatisfy { sut.zone($0) != nil })
    }

    func test_current_should_goBackToAutomatic_when_theChangesAreUnknown() {
        // Arrange
        let sut = JakimZoneList.fixture(version: 3)

        // Act & Assert
        XCTAssertNil(sut.current("WLY01", from: 2, near: nil))
        XCTAssertEqual(sut.current("WLY01", from: 3, near: nil), "WLY01")
    }

    func test_replaces_should_onlyTakeALaterUsableList() {
        // Arrange
        let bundled = JakimZoneList.bundled

        // Act & Assert
        XCTAssertTrue(JakimZoneList.fixture().replaces(bundled))
        XCTAssertFalse(bundled.replaces(bundled))
        XCTAssertFalse(JakimZoneList.fixture(updatedAt: "2026-01-01T00:00:00Z").replaces(bundled))
        XCTAssertFalse(JakimZoneList.fixture(version: 1).replaces(bundled))
        XCTAssertFalse(JakimZoneList.fixture(format: 2).replaces(bundled))
        XCTAssertFalse(JakimZoneList.fixture(zones: []).replaces(bundled))
    }

    func test_nearest_should_beNil_when_farFromMalaysia() {
        // Arrange & Act
        let zone = JakimZoneList.bundled.nearest(latitude: 51.5, longitude: -0.12)

        // Assert
        XCTAssertNil(zone)
    }
}
