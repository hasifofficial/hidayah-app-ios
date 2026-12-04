//
//  PrayerSceneTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class PrayerSceneTests: XCTestCase {
    func test_scenePhase_should_moveForwardToALaterPrayer() {
        // Arrange
        let current = Prayer.dhuhr.scenePhase

        // Act
        let target = Prayer.scenePhase(after: current, toward: .maghrib)

        // Assert
        XCTAssertEqual(target, Prayer.maghrib.scenePhase)
    }

    func test_scenePhase_should_carryOnThroughTheNight_fromIshaToFajr() {
        // Arrange
        let current = Prayer.isha.scenePhase

        // Act
        let target = Prayer.scenePhase(after: current, toward: .fajr)

        // Assert
        XCTAssertEqual(target, current + 1)
    }

    func test_scenePhase_should_keepGoingForward_onTheNextDay() {
        // Arrange: already a lap ahead, at tomorrow's Fajr.
        let current = Prayer.fajr.scenePhase + 8

        // Act
        let target = Prayer.scenePhase(after: current, toward: .dhuhr)

        // Assert
        XCTAssertEqual(target, current + Prayer.dhuhr.scenePhase)
    }

    func test_scenePhase_should_stayPut_forTheSamePrayer() {
        // Arrange
        let current = Prayer.asr.scenePhase

        // Act
        let target = Prayer.scenePhase(after: current, toward: .asr)

        // Assert
        XCTAssertEqual(target, current)
    }

    func test_style_should_matchEachPrayer_atWholePhases() {
        // Arrange
        let phase = Prayer.dhuhr.scenePhase + 8

        // Act
        let style = PrayerSceneStyle.at(phase)

        // Assert
        XCTAssertEqual(style.sunCenter, PrayerSceneStyle.style(for: .dhuhr).sunCenter)
    }

    func test_style_should_putTheSunHalfwayBetweenTimes() {
        // Arrange
        let dhuhr = PrayerSceneStyle.style(for: .dhuhr).sunCenter
        let asr = PrayerSceneStyle.style(for: .asr).sunCenter

        // Act
        let style = PrayerSceneStyle.at(Prayer.dhuhr.scenePhase + 0.5)

        // Assert
        XCTAssertEqual(style.sunCenter.x, (dhuhr.x + asr.x) / 2, accuracy: 0.001)
        XCTAssertEqual(style.sunCenter.y, (dhuhr.y + asr.y) / 2, accuracy: 0.001)
    }
}
