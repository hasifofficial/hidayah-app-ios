//
//  QiblaARGeometryTests.swift
//  hidayah-app-tests
//

import simd
import XCTest
@testable import hidayah_app

final class QiblaARGeometryTests: XCTestCase {
    func test_direction_should_pointNorthAndEastInARWorld() {
        // Arrange
        let north = 0.0
        let east = 90.0

        // Act
        let northVector = QiblaARGeometry.direction(bearing: north)
        let eastVector = QiblaARGeometry.direction(bearing: east)

        // Assert
        XCTAssertEqual(northVector.x, 0, accuracy: 0.0001)
        XCTAssertEqual(northVector.z, -1, accuracy: 0.0001)
        XCTAssertEqual(eastVector.x, 1, accuracy: 0.0001)
        XCTAssertEqual(eastVector.z, 0, accuracy: 0.0001)
    }

    func test_orientation_should_turnForwardAxisToFaceBearing() {
        // Arrange
        let bearing = 292.6

        // Act
        let forward = QiblaARGeometry.orientation(bearing: bearing).act(SIMD3<Float>(0, 0, -1))

        // Assert
        let expected = QiblaARGeometry.direction(bearing: bearing)
        XCTAssertEqual(forward.x, expected.x, accuracy: 0.0001)
        XCTAssertEqual(forward.y, 0, accuracy: 0.0001)
        XCTAssertEqual(forward.z, expected.z, accuracy: 0.0001)
    }

    func test_heading_should_roundTripDirection() {
        // Arrange
        let bearings = [0.0, 45, 119, 292.6, 359]

        // Act
        let headings = bearings.map { QiblaARGeometry.heading(of: QiblaARGeometry.direction(bearing: $0)) }

        // Assert
        for (heading, bearing) in zip(headings, bearings) {
            XCTAssertEqual(heading ?? -1, bearing, accuracy: 0.01)
        }
    }

    func test_heading_should_beNilWhenVectorIsVertical() {
        // Arrange
        let down = SIMD3<Float>(0.05, -1, 0.05)

        // Act
        let heading = QiblaARGeometry.heading(of: down)

        // Assert
        XCTAssertNil(heading)
    }

    func test_headingFromCamera_should_useLensWhenPhoneIsUpright() {
        // Arrange
        // Portrait, upright, lens facing east: camera +z (behind the lens)
        // points west, and the phone's top (camera -x) points up.
        let transform = simd_float4x4(columns: (
            SIMD4(0, -1, 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(-1, 0, 0, 0),
            SIMD4(0, 0, 0, 1)
        ))

        // Act
        let heading = QiblaARGeometry.heading(cameraTransform: transform)

        // Assert
        XCTAssertEqual(heading ?? -1, 90, accuracy: 0.01)
    }

    func test_headingFromCamera_should_useTopEdgeWhenPhoneIsFlat() {
        // Arrange
        // Flat, screen up, top edge pointing south: the lens looks at the
        // floor, so camera +z points up and camera -x points south.
        let transform = simd_float4x4(columns: (
            SIMD4(0, 0, -1, 0),
            SIMD4(-1, 0, 0, 0),
            SIMD4(0, 1, 0, 0),
            SIMD4(0, 0, 0, 1)
        ))

        // Act
        let heading = QiblaARGeometry.heading(cameraTransform: transform)

        // Assert
        XCTAssertEqual(heading ?? -1, 180, accuracy: 0.01)
    }

    func test_isAligned_should_holdAlignmentUntilReleaseTolerance() {
        // Arrange
        let drift = 7.0

        // Act
        let acquiring = QiblaARGeometry.isAligned(offset: drift, wasAligned: false)
        let holding = QiblaARGeometry.isAligned(offset: -drift, wasAligned: true)
        let releasing = QiblaARGeometry.isAligned(offset: 9, wasAligned: true)

        // Assert
        XCTAssertFalse(acquiring)
        XCTAssertTrue(holding)
        XCTAssertFalse(releasing)
    }
}
