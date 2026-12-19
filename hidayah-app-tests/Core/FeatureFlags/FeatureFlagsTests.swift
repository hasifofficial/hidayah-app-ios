//
//  FeatureFlagsTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

/// Hands back whatever the test sets, counting requests.
private final class StubFeatureService: FeatureServiceable, @unchecked Sendable {
    var result: Result<FeatureFlagResponse, Error>
    private(set) var requestCount = 0

    init(_ json: String) {
        result = Result { try Self.response(json) }
    }

    static func response(_ json: String) throws -> FeatureFlagResponse {
        try JSONDecoder().decode(FeatureFlagResponse.self, from: Data(json.utf8))
    }

    func getFeatureFlags() async throws -> FeatureFlagResponse {
        requestCount += 1
        return try result.get()
    }
}

@MainActor
final class FeatureFlagsTests: XCTestCase {
    private var store: UserDefaults!

    override func setUp() {
        super.setUp()
        store = UserDefaults(suiteName: "FeatureFlagsTests.\(UUID())")
    }

    override func tearDown() {
        store = nil
        super.tearDown()
    }

    private func file(_ flags: String) -> String {
        #"{ "flags": ["# + flags + "] }"
    }

    func test_init_should_useBuiltInDefaults_when_nothingDownloadedYet() {
        // Arrange
        let service = StubFeatureService(file(""))

        // Act
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Assert
        XCTAssertEqual(AppFeature.allCases.filter(sut.isEnabled), [.quran, .mathurat, .tracker])
        XCTAssertEqual(sut.availability.disabled, [.hisn, .prayer, .tasbih, .qibla, .rakaat, .qada, .haid])
    }

    func test_isEnabledByDefault_should_beOnOnlyForQuranMathuratAndTracker() {
        // Arrange & Act
        let defaults = AppFeature.allCases.filter(\.isEnabledByDefault)

        // Assert
        XCTAssertEqual(defaults, [.quran, .mathurat, .tracker])
    }

    func test_refresh_should_turnPrayerOn_when_flagIsTrue() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isPrayerTimeEnabled", "type": "bool", "value": true }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")
        let before = sut.isEnabled(.prayer)

        // Act
        await sut.refresh()

        // Assert
        XCTAssertFalse(before)
        XCTAssertTrue(sut.isEnabled(.prayer))
    }

    func test_refresh_should_applyAndSaveTheFile() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isQuranEnabled", "type": "bool", "value": false },
            { "key": "isQadaFastingEnabled", "type": "bool", "value": true }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()
        let relaunched = FeatureFlags(store: store, service: OfflineFeatureService(), appVersion: "2.0")

        // Assert
        XCTAssertFalse(sut.isEnabled(.quran))
        XCTAssertTrue(sut.isEnabled(.qada))
        XCTAssertEqual(sut.availability.disabled, [.quran, .hisn, .prayer, .tasbih, .qibla, .rakaat, .haid])
        XCTAssertFalse(relaunched.isEnabled(.quran))
        XCTAssertTrue(relaunched.isEnabled(.qada))
    }

    func test_refresh_should_keepLastGoodFile_when_downloadFails() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isQuranEnabled", "type": "bool", "value": false }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")
        await sut.refresh()

        // Act
        service.result = .failure(URLError(.notConnectedToInternet))
        await sut.refresh()
        service.result = Result {
            try StubFeatureService.response(#"{ "flags": [ { "key": "isQuranEnabled", "type": "bool", "value": true }, { "key": "isQuranEnabled", "type": "bool", "value": true } ] }"#)
        }
        await sut.refresh()

        // Assert
        XCTAssertEqual(service.requestCount, 3)
        XCTAssertFalse(sut.isEnabled(.quran))
        XCTAssertFalse(
            FeatureFlags(store: store, service: OfflineFeatureService(), appVersion: "2.0").isEnabled(.quran)
        )
    }

    func test_refresh_should_returnToDefaults_when_keysRemoved() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isQuranEnabled", "type": "bool", "value": false },
            { "key": "isQiblaEnabled", "type": "bool", "value": true }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")
        await sut.refresh()

        // Act
        service.result = Result { try StubFeatureService.response(file("")) }
        await sut.refresh()

        // Assert
        XCTAssertTrue(sut.isEnabled(.quran))
        XCTAssertFalse(sut.isEnabled(.qibla))
    }

    func test_isEnabled_should_useDefault_when_valueHasWrongType() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isQuranEnabled", "type": "bool", "value": "false" },
            { "key": "isTasbihEnabled", "type": "bool", "value": "true" }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()

        // Assert
        XCTAssertTrue(sut.isEnabled(.quran))
        XCTAssertFalse(sut.isEnabled(.tasbih))
    }

    func test_typedReaders_should_returnValue_or_default() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "warningDays", "type": "int", "value": 14 },
            { "key": "holdSeconds", "type": "double", "value": 0.8 },
            { "key": "message", "type": "string", "value": "Salam" },
            { "key": "banner", "type": "json", "value": ["a"] }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.int("warningDays", default: 30), 14)
        XCTAssertEqual(sut.double("holdSeconds", default: 1), 0.8)
        XCTAssertEqual(sut.double("warningDays", default: 1), 14)
        XCTAssertEqual(sut.string("message", default: ""), "Salam")
        XCTAssertEqual(sut.json("banner"), .array([.string("a")]))
        XCTAssertEqual(sut.int("message", default: 30), 30)
        XCTAssertEqual(sut.string("missing", default: "fallback"), "fallback")
        XCTAssertTrue(sut.bool("missing", default: true))
        XCTAssertNil(sut.json("message"))
    }

    func test_flagKey_should_matchTheBackendKeys() {
        // Arrange & Act
        let keys = AppFeature.allCases.map(\.flagKey.rawValue)

        // Assert
        XCTAssertEqual(keys, [
            "isQuranEnabled",
            "isMathuratEnabled",
            "isHisnulMuslimEnabled",
            "isPrayerTimeEnabled",
            "isTasbihEnabled",
            "isQiblaEnabled",
            "isRakaatTrackerEnabled",
            "isQadaFastingEnabled",
            "isHaidTrackerEnabled",
            "isIstiqamahTrackerEnabled"
        ])
    }

    func test_isQiblaAREnabled_should_beOff_when_fileDoesNotSetIt() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isQiblaEnabled", "type": "bool", "value": true }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")
        let before = sut.isQiblaAREnabled

        // Act
        await sut.refresh()

        // Assert
        XCTAssertFalse(before)
        XCTAssertFalse(sut.isQiblaAREnabled)
    }

    func test_isQiblaAREnabled_should_followFlag() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "isQiblaAREnabled", "type": "bool", "value": true }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()

        // Assert
        XCTAssertTrue(sut.isQiblaAREnabled)
        XCTAssertEqual(FeatureFlagKey.isQiblaAREnabled.rawValue, "isQiblaAREnabled")
    }

    func test_quickAccessSurahNumbers_should_followFlag() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "quranQuickAccessSurahs", "type": "json", "value": [36, 67] }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")
        let before = sut.quickAccessSurahNumbers

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(before, QuickAccessSurahs.defaultNumbers)
        XCTAssertEqual(sut.quickAccessSurahNumbers, [36, 67])
    }

    func test_whatsNew_should_showEveryPage_when_noFlags() {
        // Arrange
        let sut = FeatureFlags(store: store, service: OfflineFeatureService(), appVersion: "2.0")

        // Act
        let release = sut.whatsNew(.current)

        // Assert
        XCTAssertEqual(release, .current)
    }

    func test_whatsNew_should_useConfig_when_present() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "iosWhatsNewPagesConfig", "type": "json", "value": {
              "version": "2.1",
              "pages": [ { "image": "WhatsNewQada", "imageUrl": "https://example.com/qada.png",
                           "title": "Qada", "description": "Track fasts", "position": 1 } ]
            } }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()
        let release = sut.whatsNew(.current)

        // Assert
        XCTAssertEqual(release?.version, "2.1")
        XCTAssertEqual(release?.features.map(\.titleKey), ["Qada"])
    }

    func test_whatsNew_should_ignoreAndroidConfig() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "androidWhatsNewPagesConfig", "type": "json", "value": {
              "version": "3.0",
              "pages": [ { "image": "WhatsNewQada", "imageUrl": "https://example.com/qada.png", "title": "Android", "description": "x" } ]
            } }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.whatsNew(.current), .current)
    }

    func test_whatsNew_should_useFallback_when_configPagesAllInvalid() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "iosWhatsNewPagesConfig", "type": "json", "value": {
              "version": "2.1",
              "pages": [ { "image": "WhatsNewMisspelt", "title": "x", "description": "x" } ]
            } }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.whatsNew(.current), .current)
    }

    func test_whatsNew_should_beNil_when_configHasNoPages() async {
        // Arrange
        let service = StubFeatureService(file("""
            { "key": "iosWhatsNewPagesConfig", "type": "json", "value": { "version": "2.1", "pages": [] } }
            """))
        let sut = FeatureFlags(store: store, service: service, appVersion: "2.0")

        // Act
        await sut.refresh()

        // Assert
        XCTAssertNil(sut.whatsNew(.current))
    }

}
