//
//  FeatureAvailabilityTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class FeatureAvailabilityTests: XCTestCase {
    func test_all_should_showEveryTabAndFeature() {
        // Arrange
        let sut = FeatureAvailability.all

        // Act & Assert
        XCTAssertEqual(sut.visibleTabs, AppTab.allCases)
        XCTAssertEqual(sut.exploreFeatures, AppFeature.allCases)
    }

    func test_visibleTabs_should_hideTracker_when_trackerOff() {
        // Arrange
        let sut = FeatureAvailability(disabled: [.tracker])

        // Act & Assert
        XCTAssertEqual(sut.visibleTabs, [.home, .reading, .search])
        XCTAssertFalse(sut.exploreFeatures.contains(.tracker))
    }

    func test_visibleTabs_should_keepReading_when_onlyQuranOff() {
        // Arrange
        let sut = FeatureAvailability(disabled: [.quran])

        // Act & Assert
        XCTAssertEqual(sut.visibleTabs, AppTab.allCases)
    }

    func test_visibleTabs_should_hideReadingAndSearch_when_quranAndMathuratOff() {
        // Arrange
        let sut = FeatureAvailability(disabled: [.quran, .mathurat])

        // Act & Assert
        XCTAssertEqual(sut.visibleTabs, [.home, .tracker])
    }

    func test_allowedPrefix_should_cutPathAtFirstDisabledScreen() {
        // Arrange
        let sut = FeatureAvailability(disabled: [.qada])
        let path: [AppRoute] = [.explore, .qadaFasting, .qibla]

        // Act
        let allowed = sut.allowedPrefix(of: path)

        // Assert
        XCTAssertEqual(allowed, [.explore])
    }

    func test_routeFeature_should_groupQuranAndTrackerScreens() {
        // Arrange & Act & Assert
        XCTAssertNil(AppRoute.explore.feature)
        XCTAssertEqual(AppRoute.bookmarkList.feature, .quran)
        XCTAssertEqual(AppRoute.surahDetail(surahNumber: 1, title: nil, bookmarkedAyah: nil).feature, .quran)
        XCTAssertEqual(AppRoute.trackerDay(dayKey: "2026-11-28").feature, .tracker)
        XCTAssertEqual(AppRoute.qadaFasting.feature, .qada)
        XCTAssertEqual(AppRoute.rakaat.feature, .rakaat)
    }

    func test_hiddenByUser_should_hideFeatureButStayAllowedByFlags() {
        // Arrange
        let sut = FeatureAvailability(hiddenByUser: [.haid])

        // Act & Assert
        XCTAssertFalse(sut.isEnabled(.haid))
        XCTAssertTrue(sut.isAllowedByFlags(.haid))
        XCTAssertFalse(sut.exploreFeatures.contains(.haid))
        XCTAssertFalse(sut.allows(.haidCalendar))
    }

    func test_isAllowedByFlags_should_beFalse_when_flagIsOff() {
        // Arrange
        let sut = FeatureAvailability(disabled: [.haid])

        // Act & Assert
        XCTAssertFalse(sut.isAllowedByFlags(.haid))
    }

    func test_hiding_should_addAndRemoveUserHiddenFeature() {
        // Arrange
        let sut = FeatureAvailability.all

        // Act
        let hidden = sut.hiding(.haid, when: true)
        let shown = hidden.hiding(.haid, when: false)

        // Assert
        XCTAssertEqual(hidden.hiddenByUser, [.haid])
        XCTAssertFalse(hidden.isEnabled(.haid))
        XCTAssertEqual(shown, sut)
    }

    func test_routeFeature_should_mapHaidScreens() {
        // Arrange & Act & Assert
        XCTAssertEqual(AppRoute.haid.feature, .haid)
        XCTAssertEqual(AppRoute.haidCalendar.feature, .haid)
    }
}
