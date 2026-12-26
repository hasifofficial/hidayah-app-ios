//
//  HomeShortcutsTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class HomeShortcutsTests: XCTestCase {
    func test_decode_should_returnDefaults_when_nothingIsStored() {
        // Arrange
        let stored: [String?] = [nil, "", "unknown,,"]

        // Act
        let decoded = stored.map(HomeShortcuts.decode)

        // Assert
        for features in decoded {
            XCTAssertEqual(features, [.quran, .mathurat, .tasbih])
        }
    }

    func test_decode_should_keepOrderAndDropUnknownOrRepeatedFeatures() {
        // Arrange
        let raw = "tracker,gone,quran,tracker"

        // Act
        let features = HomeShortcuts.decode(raw)

        // Assert
        XCTAssertEqual(features, [.tracker, .quran])
    }

    func test_decode_should_capAtLimit() {
        // Arrange
        let raw = "tracker,tasbih,mathurat,quran,qibla,hisn,qada"

        // Act
        let features = HomeShortcuts.decode(raw)

        // Assert
        XCTAssertEqual(features, [.tracker, .tasbih, .mathurat, .quran, .qibla, .hisn])
    }

    func test_saveAndLoad_should_roundTrip() throws {
        // Arrange
        let store = try XCTUnwrap(UserDefaults(suiteName: "HomeShortcutsTests.\(UUID())"))

        // Act
        HomeShortcuts.save([.tasbih, .tracker], to: store)
        let loaded = HomeShortcuts.load(from: store)

        // Assert
        XCTAssertEqual(loaded, [.tasbih, .tracker])
        XCTAssertEqual(store.string(forKey: "homeShortcuts"), "tasbih,tracker")
    }

    func test_features_should_showOnlyPicked_when_onIPhone() {
        // Arrange
        let widths: [CGFloat] = [0, 343, 370, 408]

        // Act
        let rows = widths.map { HomeShortcuts.features(picked: [.tracker, .tasbih], fitting: $0) }

        // Assert
        XCTAssertEqual(rows, Array(repeating: [.tracker, .tasbih], count: widths.count))
    }

    func test_features_should_addExtrasAfterPicked_when_wide() {
        // Arrange
        let picked: [AppFeature] = [.tracker, .tasbih]

        // Act
        let medium = HomeShortcuts.features(picked: picked, fitting: 700)
        let wide = HomeShortcuts.features(picked: picked, fitting: 1000)

        // Assert
        XCTAssertEqual(medium, [.tracker, .tasbih, .quran, .mathurat, .hisn])
        XCTAssertEqual(wide, medium + [.qibla])
    }

    func test_features_should_skipDisabledFeatures_when_wide() {
        // Arrange
        let disabled: Set<AppFeature> = [.quran, .hisn]

        // Act
        let features = HomeShortcuts.features(picked: HomeShortcuts.defaults, fitting: 802) {
            !disabled.contains($0)
        }

        // Assert
        XCTAssertEqual(features, [.mathurat, .tasbih, .qibla, .rakaat, .qada, .prayer])
    }

    func test_features_should_showExactlyPicked_when_enoughForWide() {
        // Arrange
        let picked: [AppFeature] = [.haid, .tracker, .qibla, .quran]

        // Act
        let wide = HomeShortcuts.features(picked: picked, fitting: 1000)
        let narrow = HomeShortcuts.features(picked: picked, fitting: 370)

        // Assert
        XCTAssertEqual(wide, picked)
        XCTAssertEqual(narrow, [.haid, .tracker, .qibla])
    }

    func test_features_should_leaveOutHaid_unlessPicked() {
        // Arrange
        let width: CGFloat = 3000

        // Act
        let automatic = HomeShortcuts.features(picked: HomeShortcuts.defaults, fitting: width)
        let picked = HomeShortcuts.features(picked: [.haid], fitting: width)

        // Assert
        XCTAssertFalse(automatic.contains(.haid))
        XCTAssertEqual(picked.first, .haid)
    }
}
