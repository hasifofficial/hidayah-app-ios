//
//  WhatsNewReleaseTests.swift
//  hidayah-app-tests
//

import UIKit
import XCTest
@testable import hidayah_app

final class WhatsNewReleaseTests: XCTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
    }

    func test_isUnseen_should_beTrue_when_nothingWasSeen() {
        // Arrange
        let release = WhatsNewRelease.current

        // Act
        let isUnseen = release.isUnseen

        // Assert
        XCTAssertTrue(isUnseen)
    }

    func test_markSeen_should_hideTheSameRelease() {
        // Arrange
        let release = WhatsNewRelease.current

        // Act
        release.markSeen()

        // Assert
        XCTAssertFalse(release.isUnseen)
        XCTAssertEqual(
            Storage.load(key: .whatsNewLastSeenVersion) as? String,
            release.version
        )
    }

    func test_isUnseen_should_beTrue_when_aNewerReleaseShips() {
        // Arrange
        WhatsNewRelease(version: "1.0", features: []).markSeen()

        // Act
        let isUnseen = WhatsNewRelease(version: "2.0", features: []).isUnseen

        // Assert
        XCTAssertTrue(isUnseen)
    }

    func test_current_should_haveAnIllustrationAndTextForEveryFeature() {
        // Arrange
        let features = WhatsNewRelease.current.features

        // Act
        let missing = features.filter { feature in
            UIImage(named: feature.illustration) == nil
                || NSLocalizedString(feature.titleKey, comment: "") == feature.titleKey
                || NSLocalizedString(feature.bodyKey, comment: "") == feature.bodyKey
        }

        // Assert
        XCTAssertFalse(features.isEmpty)
        XCTAssertEqual(missing.map(\.id), [])
    }

    // MARK: Feature flags

    private func config(_ json: String) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: Data(json.utf8))
    }

    func test_current_should_beOnePerformancePage_forThisAppVersion() {
        // Arrange & Act
        let release = WhatsNewRelease.current

        // Assert
        XCTAssertEqual(release.version, AppVersion.current)
        XCTAssertEqual(release.features.map(\.illustration), ["WhatsNewPerformance"])
        XCTAssertEqual(
            NSLocalizedString(release.features[0].titleKey, comment: ""),
            "Faster and More Reliable"
        )
    }

    func test_initConfig_should_beNil_when_noPageCanShow() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "image": "WhatsNewMisspelt", "title": "Bad image", "description": "x" },
              { "image": "WhatsNewQada", "description": "No title" }
            ] }
            """)

        // Act
        let release = WhatsNewRelease(config: value)

        // Assert
        XCTAssertNil(release)
    }

    func test_initConfig_should_readVersionAndPagesSortedByPosition() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "image": "WhatsNewMushaf", "title": "B", "description": "Second", "position": 2 },
              { "image": "WhatsNewQada", "title": "No position", "description": "Last" },
              { "image": "WhatsNewQibla", "title": "A", "description": "First", "position": 1 }
            ] }
            """)

        // Act
        let release = try XCTUnwrap(WhatsNewRelease(config: value))

        // Assert
        XCTAssertEqual(release.version, "2.1")
        XCTAssertEqual(release.features.map(\.titleKey), ["A", "B", "No position"])
        XCTAssertEqual(release.features.first?.bodyKey, "First")
        XCTAssertEqual(release.features.first?.illustration, "WhatsNewQibla")
    }

    func test_initConfig_should_skipIncompletePages() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "title": "No image", "description": "x" },
              { "image": "WhatsNewFromAFutureVersion", "title": "Unknown image", "description": "x" },
              { "image": "WhatsNewQada", "description": "No title" },
              { "image": "WhatsNewQada", "title": "No description" },
              "not a page",
              { "image": "WhatsNewQada", "title": "Kept", "description": "ok", "position": "1" }
            ] }
            """)

        // Act
        let release = try XCTUnwrap(WhatsNewRelease(config: value))

        // Assert
        XCTAssertEqual(release.features.map(\.titleKey), ["Kept"])
    }

    func test_initConfig_should_beNil_when_versionOrPagesMissing() throws {
        // Arrange & Act & Assert
        XCTAssertNil(WhatsNewRelease(config: nil))
        XCTAssertNil(WhatsNewRelease(config: .array([])))
        XCTAssertNil(WhatsNewRelease(config: try config(#"{ "pages": [] }"#)))
        XCTAssertNil(WhatsNewRelease(config: try config(#"{ "version": "", "pages": [] }"#)))
        XCTAssertNil(WhatsNewRelease(config: try config(#"{ "version": "2.1" }"#)))
    }

    func test_initConfig_should_beShownOncePerVersion() throws {
        // Arrange
        let first = try XCTUnwrap(WhatsNewRelease(config: config(#"{ "version": "2.1", "pages": [] }"#)))
        let next = try XCTUnwrap(WhatsNewRelease(config: config(#"{ "version": "2.2", "pages": [] }"#)))

        // Act
        first.markSeen()

        // Assert
        XCTAssertFalse(first.isUnseen)
        XCTAssertTrue(next.isUnseen)
    }
}
