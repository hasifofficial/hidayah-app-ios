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
        let languages: [AppLanguage] = [.english, .malay, .indonesian]

        // Act
        let titles = languages.map(\.title)

        // Assert
        XCTAssertEqual(titles, ["English", "Bahasa Melayu", "Bahasa Indonesia"])
    }
}
