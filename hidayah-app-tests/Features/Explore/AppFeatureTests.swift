//
//  AppFeatureTests.swift
//  hidayah-app-tests
//

import UIKit
import XCTest
@testable import hidayah_app

@MainActor
final class AppFeatureTests: XCTestCase {
    func test_allCases_should_listMainFeaturesInOrder() {
        // Arrange
        let expected: [AppFeature] = [.quran, .mathurat, .hisn, .prayer, .tasbih, .qibla, .rakaat, .qada, .haid, .tracker]

        // Act
        let features = AppFeature.allCases

        // Assert
        XCTAssertEqual(features, expected)
        XCTAssertEqual(AppFeature.tracker.title, "Istiqamah Tracker")
    }

    func test_features_should_haveLocalizedText() {
        // Arrange
        let features = AppFeature.allCases

        // Act
        let missing = features.filter {
            $0.title.isEmpty
                || $0.subtitle.hasPrefix("explore_")
                || $0.title.hasPrefix("explore_")
        }

        // Assert
        XCTAssertEqual(missing, [])
    }

    func test_tasbih_should_useBeadIcon() {
        // Arrange
        let feature = AppFeature.tasbih

        // Act
        let assetIcon = feature.assetIcon

        // Assert
        XCTAssertEqual(assetIcon, "TasbihIconFill")
        XCTAssertNil(AppFeature.quran.assetIcon)
    }

    func test_rakaat_should_usePrayerMatIcon() {
        // Arrange
        let feature = AppFeature.rakaat

        // Act
        let assetIcon = feature.assetIcon

        // Assert
        XCTAssertEqual(assetIcon, "RakaatIconFill")
        XCTAssertNotNil(assetIcon.flatMap { UIImage(named: $0) })
    }

    func test_illustrations_should_existInAssetCatalog() {
        // Arrange
        let names = AppFeature.allCases.map(\.illustration)
            + MathuratTime.allCases.map(\.illustration)
            + Prayer.allCases.map(\.illustration)
            + [
                AppFeature.allIllustration,
                Illustration.quranClosed,
                Illustration.bookmark,
                Illustration.mathuratEvening,
                Illustration.calendar,
                Illustration.search,
                Illustration.kaaba,
                Illustration.rakaatPlacement,
                Illustration.rakaatSujood,
                Illustration.rakaatWatch,
                Illustration.qadaMoon,
                Illustration.qadaMoonFull,
                Illustration.rakaatPhone,
                Illustration.rakaatFocus,
                Illustration.nifas,
                Illustration.ghusl,
                Illustration.haidCalendar,
                Illustration.note,
                Illustration.noteAdd,
                Illustration.noteEdit
            ]

        // Act
        let missing = names.filter { UIImage(named: $0) == nil }

        // Assert
        XCTAssertEqual(missing, [])
        XCTAssertEqual(AppFeature.mathurat.illustration, "IllustrationMathurat")
    }

    func test_open_should_pushRouteFeatureOnCurrentStack() {
        // Arrange
        let router = AppRouter()
        router.homePath = [.explore]

        // Act
        router.open(.quran)

        // Assert
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.homePath, [.explore, .quranList])
    }

    func test_open_should_switchTab_when_featureIsATab() {
        // Arrange
        let router = AppRouter()
        router.homePath = [.explore]

        // Act
        router.open(.tracker)

        // Assert
        XCTAssertEqual(router.selectedTab, .tracker)
        XCTAssertEqual(router.savedHomePath, [.explore])
    }

    func test_open_should_pushQibla() {
        // Arrange
        let router = AppRouter()
        router.homePath = [.explore]

        // Act
        router.open(.qibla)

        // Assert
        XCTAssertEqual(router.homePath, [.explore, .qibla])
        XCTAssertEqual(AppFeature.qibla.title, "Qibla")
    }

    func test_open_should_pushQadaFasting() {
        // Arrange
        let router = AppRouter()
        router.homePath = [.explore]

        // Act
        router.open(.qada)

        // Assert
        XCTAssertEqual(router.homePath, [.explore, .qadaFasting])
        XCTAssertEqual(AppFeature.qada.title, "Qada Fasting")
        XCTAssertEqual(AppFeature.qada.illustration, "IllustrationQada")
    }
}
