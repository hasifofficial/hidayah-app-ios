//
//  AppLanguageTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class AppLanguageTests: XCTestCase {
    private let domain = "com.hasifofficial.simple-quran.tests.app-language"

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removePersistentDomain(forName: domain)
    }

    override func tearDown() {
        UserDefaults.standard.removePersistentDomain(forName: domain)
        super.tearDown()
    }

    func test_language_should_followDevice_when_nothingChosen() {
        // Arrange
        let store = AppLanguageStore(domain: domain)

        // Act
        let language = store.language

        // Assert
        XCTAssertEqual(language, .system)
    }

    func test_setLanguage_should_keepItInAppleLanguages() {
        // Arrange
        let store = AppLanguageStore(domain: domain)

        // Act
        store.setLanguage(.malay)

        // Assert
        XCTAssertEqual(store.language, .malay)
        XCTAssertEqual(
            UserDefaults(suiteName: domain)?.persistentDomain(forName: domain)?["AppleLanguages"] as? [String],
            ["ms"]
        )
    }

    func test_setLanguage_should_removeChoice_when_followDeviceChosen() {
        // Arrange
        let store = AppLanguageStore(domain: domain)
        store.setLanguage(.indonesian)

        // Act
        store.setLanguage(.system)

        // Assert
        XCTAssertEqual(store.language, .system)
        XCTAssertNil(UserDefaults(suiteName: domain)?.persistentDomain(forName: domain)?["AppleLanguages"])
    }

    func test_language_should_matchRegionalCode_when_settingsChoseIt() {
        // Arrange
        UserDefaults(suiteName: domain)?.set(["id-ID"], forKey: "AppleLanguages")
        let store = AppLanguageStore(domain: domain)

        // Act
        let language = store.language

        // Assert
        XCTAssertEqual(language, .indonesian)
    }

    func test_title_should_nameEachLanguageInItself() {
        // Arrange
        let languages: [AppLanguage] = [.english, .malay, .chinese, .tamil, .indonesian]

        // Act
        let titles = languages.map(\.title)

        // Assert
        XCTAssertEqual(titles, ["English", "Bahasa Melayu", "简体中文", "தமிழ்", "Bahasa Indonesia"])
    }

    func test_language_should_beChinese_when_settingsChoseChineseForMalaysia() {
        // Arrange
        UserDefaults(suiteName: domain)?.set(["zh-Hans-MY"], forKey: "AppleLanguages")
        let store = AppLanguageStore(domain: domain)

        // Act
        let language = store.language

        // Assert
        XCTAssertEqual(language, .chinese)
    }

    func test_setLanguage_should_keepTamilCode() {
        // Arrange
        let store = AppLanguageStore(domain: domain)

        // Act
        store.setLanguage(.tamil)

        // Assert
        XCTAssertEqual(store.language, .tamil)
        XCTAssertEqual(
            UserDefaults(suiteName: domain)?.persistentDomain(forName: domain)?["AppleLanguages"] as? [String],
            ["ta"]
        )
    }
}
