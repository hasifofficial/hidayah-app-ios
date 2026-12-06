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

    /// The What's New page art is hosted now, so these tests stand in a
    /// catalog that still has a few of the old names.
    private func release(from value: JSONValue) -> WhatsNewRelease? {
        WhatsNewRelease(config: value, hasImage: { ["WhatsNewQada", "WhatsNewMushaf", "WhatsNewQibla"].contains($0) })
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
        let release = release(from: value)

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
        let release = try XCTUnwrap(release(from: value))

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
        let release = try XCTUnwrap(release(from: value))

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

    // MARK: Hosted images

    func test_initConfig_should_readImageUrls_when_given() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "image": "WhatsNewQada",
                "imageUrl": "https://cdn.example.com/whatsnew_qada_light.png",
                "imageUrlDark": "https://cdn.example.com/whatsnew_qada_dark.png",
                "title": "Qada", "description": "x" }
            ] }
            """)

        // Act
        let feature = try XCTUnwrap(release(from: value)?.features.first)

        // Assert
        XCTAssertEqual(feature.illustration, "WhatsNewQada")
        XCTAssertEqual(feature.imageURL(for: .light)?.absoluteString, "https://cdn.example.com/whatsnew_qada_light.png")
        XCTAssertEqual(feature.imageURL(for: .dark)?.absoluteString, "https://cdn.example.com/whatsnew_qada_dark.png")
    }

    func test_imageURL_should_useLightUrlInDarkMode_when_noDarkUrl() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "image": "WhatsNewQada", "imageUrl": "https://cdn.example.com/qada.png",
                "title": "Qada", "description": "x" }
            ] }
            """)

        // Act
        let feature = try XCTUnwrap(release(from: value)?.features.first)

        // Assert
        XCTAssertEqual(feature.imageURL(for: .dark)?.absoluteString, "https://cdn.example.com/qada.png")
    }

    func test_initConfig_should_keepPage_when_imageIsNotBundledButHasImageUrl() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "image": "WhatsNewFromAFutureVersion", "imageUrl": "https://cdn.example.com/future.png",
                "title": "Future", "description": "x" },
              { "imageUrl": "https://cdn.example.com/only-url.png", "title": "Only URL", "description": "x" }
            ] }
            """)

        // Act
        let release = try XCTUnwrap(release(from: value))

        // Assert
        XCTAssertEqual(release.features.map(\.titleKey), ["Future", "Only URL"])
        XCTAssertEqual(release.features.map(\.illustration), ["", ""])
        XCTAssertNotEqual(release.features[0].id, release.features[1].id)
    }

    func test_initConfig_should_ignoreImageUrl_when_notHttps() throws {
        // Arrange
        let value = try config("""
            { "version": "2.1", "pages": [
              { "imageUrl": "http://cdn.example.com/insecure.png", "title": "Insecure", "description": "x" },
              { "imageUrl": "not a url", "title": "Garbage", "description": "x" },
              { "imageUrl": 42, "title": "Number", "description": "x" },
              { "image": "WhatsNewQada", "imageUrl": "ftp://cdn.example.com/qada.png",
                "imageUrlDark": "https://cdn.example.com/dark.png", "title": "Kept", "description": "x" }
            ] }
            """)

        // Act
        let release = try XCTUnwrap(release(from: value))

        // Assert
        XCTAssertEqual(release.features.map(\.titleKey), ["Kept"])
        XCTAssertNil(release.features[0].imageURL)
        XCTAssertNil(release.features[0].darkImageURL)
    }

    func test_initConfig_should_useImageUrl_when_imageIsNoLongerBundled() throws {
        // Arrange: the live config still names the old asset, which this
        // build no longer ships.
        let value = try config("""
            { "version": "2.0", "pages": [
              { "image": "WhatsNewQada",
                "imageUrl": "https://hidayah.hasifofficial.com/mobile/assets/whatsnew/whatsnew_qada_light.png",
                "title": "Qada", "description": "x" },
              { "image": "WhatsNewMushaf", "title": "No URL", "description": "x" }
            ] }
            """)

        // Act
        let release = try XCTUnwrap(WhatsNewRelease(config: value))

        // Assert
        XCTAssertNil(UIImage(named: "WhatsNewQada"))
        XCTAssertEqual(release.features.map(\.titleKey), ["Qada"])
        XCTAssertEqual(release.features[0].illustration, "")
        XCTAssertNotNil(release.features[0].imageURL)
    }

    func test_placeholder_should_beBundled_forPagesWithHostedArt() {
        // Arrange
        let name = WhatsNewIllustration.placeholder

        // Act
        let image = UIImage(named: name)

        // Assert
        XCTAssertNotNil(image)
    }
}
