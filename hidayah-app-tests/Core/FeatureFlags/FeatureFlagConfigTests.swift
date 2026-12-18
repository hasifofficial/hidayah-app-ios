//
//  FeatureFlagConfigTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class FeatureFlagConfigTests: XCTestCase {
    private func decode(_ json: String, appVersion: String = "2.0") throws -> FeatureFlagConfig {
        let response = try JSONDecoder().decode(FeatureFlagResponse.self, from: Data(json.utf8))
        return try FeatureFlagConfig.resolve(response, appVersion: appVersion)
    }

    private func file(_ flags: String) -> String {
        """
        { "flags": [\(flags)] }
        """
    }

    func test_resolve_should_readTheBackendFile() throws {
        // Arrange
        let json = file("""
            { "key": "isQuranEnabled", "type": "bool", "value": true },
            { "key": "isQadaFastingEnabled", "type": "bool", "value": false }
            """)

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertEqual(config.flags, [
            "isQuranEnabled": .bool(true),
            "isQadaFastingEnabled": .bool(false)
        ])
    }

    func test_resolve_should_readEveryType() throws {
        // Arrange
        let json = file("""
            { "key": "warningDays", "type": "int", "value": 30 },
            { "key": "holdSeconds", "type": "double", "value": 0.8 },
            { "key": "message", "type": "string", "value": "Salam" },
            { "key": "banner", "type": "json", "value": { "title": "Hi", "items": [1, true, null] } }
            """)

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertEqual(config.flags["warningDays"], .int(30))
        XCTAssertEqual(config.flags["holdSeconds"], .double(0.8))
        XCTAssertEqual(config.flags["message"], .string("Salam"))
        XCTAssertEqual(
            config.flags["banner"],
            .json(.object([
                "title": .string("Hi"),
                "items": .array([.number(1), .bool(true), .null])
            ]))
        )
    }

    func test_resolve_should_dropFlag_when_valueDoesNotMatchType() throws {
        // Arrange
        let json = file("""
            { "key": "isQuranEnabled", "type": "bool", "value": "false" },
            { "key": "warningDays", "type": "int", "value": 2.5 },
            { "key": "isTasbihEnabled", "type": "bool", "value": 1 }
            """)

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertTrue(config.flags.isEmpty)
    }

    func test_resolve_should_dropFlag_when_typeIsUnknown() throws {
        // Arrange
        let json = file("""
            { "key": "startsAt", "type": "date", "value": "2027-01-01" },
            { "key": "isQiblaEnabled", "type": "bool", "value": false }
            """)

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertEqual(config.flags, ["isQiblaEnabled": .bool(false)])
    }

    func test_resolve_should_dropFlag_when_appIsOlderThanMinVersion() throws {
        // Arrange
        let json = file("""
            { "key": "isQadaFastingEnabled", "type": "bool", "value": false, "minVersion": { "ios": "2.1" } },
            { "key": "isQiblaEnabled", "type": "bool", "value": false, "minVersion": { "ios": "2.0", "android": "9.0" } }
            """)

        // Act
        let config = try decode(json, appVersion: "2.0")

        // Assert
        XCTAssertNil(config.flags["isQadaFastingEnabled"])
        XCTAssertEqual(config.flags["isQiblaEnabled"], .bool(false))
    }

    func test_resolve_should_useIOSOverride_and_ignoreOtherPlatforms() throws {
        // Arrange
        let json = file("""
            { "key": "isQuranEnabled", "type": "bool", "value": true, "platforms": { "ios": { "value": false } } },
            { "key": "isTasbihEnabled", "type": "bool", "value": true, "platforms": { "android": { "value": false } } }
            """)

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertEqual(config.flags["isQuranEnabled"], .bool(false))
        XCTAssertEqual(config.flags["isTasbihEnabled"], .bool(true))
    }

    func test_resolve_should_ignoreExtraFields() throws {
        // Arrange
        let json = file("""
            { "key": "isQuranEnabled", "type": "bool", "value": false, "description": "Quran", "owner": "admin" }
            """)

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertEqual(config.flags, ["isQuranEnabled": .bool(false)])
    }

    func test_resolve_should_rejectFile_when_keyRepeats() {
        // Arrange
        let json = file("""
            { "key": "isQuranEnabled", "type": "bool", "value": true },
            { "key": "isQuranEnabled", "type": "bool", "value": false }
            """)

        // Act & Assert
        XCTAssertThrowsError(try decode(json)) { error in
            XCTAssertEqual(error as? FeatureFlagConfig.ResolveFailure, .duplicateKey("isQuranEnabled"))
        }
    }

    func test_resolve_should_ignoreFieldsItDoesNotKnow_like_theOldFilesSchemaVersion() throws {
        // Arrange: the old static file, and copies saved from it before this version
        let json = """
        { "schemaVersion": 1, "updatedAt": "2026-11-28T00:00:00Z",
          "flags": [ { "key": "isQuranEnabled", "type": "bool", "value": true } ] }
        """

        // Act & Assert
        XCTAssertEqual(try decode(json).flags, ["isQuranEnabled": .bool(true)])
    }

    func test_resolve_should_readThePortalResponse() throws {
        // Arrange: what the Experiments Portal sends when the app gives its platform
        let json = """
        { "flags": [
            { "key": "isQiblaAREnabled", "type": "bool", "value": true },
            { "key": "maxReminders", "type": "int", "value": 3 },
            { "key": "quranQuickAccessSurahs", "type": "json", "value": [18, 36] }
        ] }
        """

        // Act
        let config = try decode(json)

        // Assert
        XCTAssertEqual(config.flags, [
            "isQiblaAREnabled": .bool(true),
            "maxReminders": .int(3),
            "quranQuickAccessSurahs": .json(.array([.number(18), .number(36)]))
        ])
    }

    func test_resolve_should_stillUseIOSValue_when_portalListsPlatforms() throws {
        // Arrange: what the portal sends when the platform isn't given
        let json = """
        { "flags": [
            { "key": "isQiblaAREnabled", "type": "bool", "value": false, "platforms": { "ios": { "value": true } } }
        ] }
        """

        // Act & Assert
        XCTAssertEqual(try decode(json).flags["isQiblaAREnabled"], .bool(true))
    }

    func test_appVersionCompare_should_compareEachPart() {
        // Arrange & Act & Assert
        XCTAssertEqual(AppVersion.compare("2.0", "2.1"), .orderedAscending)
        XCTAssertEqual(AppVersion.compare("2.10", "2.9"), .orderedDescending)
        XCTAssertEqual(AppVersion.compare("2", "2.0.0"), .orderedSame)
        XCTAssertEqual(AppVersion.compare("2.0.1", "2.0"), .orderedDescending)
    }
}
