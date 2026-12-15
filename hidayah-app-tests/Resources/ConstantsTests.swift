//
//  ConstantsTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

final class ConstantsTests: XCTestCase {
    func test_constants_should_exposeContactLinks() {
        // Arrange
        // Nothing to arrange beyond the clean state from setUp.

        // Act
        let urls = [Constants.websiteUrl, Constants.privacyUrl, Constants.termConditionUrl]

        // Assert
        XCTAssertEqual(Constants.feedbackEmail, "mohammadhasifafiq@gmail.com")
        XCTAssertTrue(urls.allSatisfy { URL(string: $0)?.scheme == "https" })
    }

    func test_websiteUrl_should_useRootPage_when_languageIsEnglish() {
        // Arrange
        let english = Locale(identifier: "en")

        // Act
        let url = Constants.websiteUrl(path: "privacy_policy.html", language: english)

        // Assert
        XCTAssertEqual(url, "https://hidayah.hasifofficial.com/privacy_policy.html")
    }

    func test_websiteUrl_should_useMalayFolder_when_languageIsMalay() {
        // Arrange
        let malay = Locale(identifier: "ms")

        // Act
        let url = Constants.websiteUrl(path: "term_condition.html", language: malay)

        // Assert
        XCTAssertEqual(url, "https://hidayah.hasifofficial.com/ms/term_condition.html")
    }

    func test_websiteUrl_should_useIndonesianFolder_when_languageIsIndonesian() {
        // Arrange
        let indonesian = Locale(identifier: "id")

        // Act
        let url = Constants.websiteUrl(path: "", language: indonesian)

        // Assert
        XCTAssertEqual(url, "https://hidayah.hasifofficial.com/id/")
    }

    func test_websiteUrl_should_useChineseFolder_when_languageIsSimplifiedChinese() {
        // Arrange
        let chinese = Locale(identifier: "zh-Hans")

        // Act
        let url = Constants.websiteUrl(path: "privacy_policy.html", language: chinese)

        // Assert
        XCTAssertEqual(url, "https://hidayah.hasifofficial.com/zh/privacy_policy.html")
    }

    func test_websiteUrl_should_useTamilFolder_when_languageIsTamil() {
        // Arrange
        let tamil = Locale(identifier: "ta")

        // Act
        let url = Constants.websiteUrl(path: "term_condition.html", language: tamil)

        // Assert
        XCTAssertEqual(url, "https://hidayah.hasifofficial.com/ta/term_condition.html")
    }

    func test_websiteUrl_should_fallBackToEnglish_when_languageHasNoPages() {
        // Arrange
        let french = Locale(identifier: "fr")

        // Act
        let url = Constants.websiteUrl(path: "privacy_policy.html", language: french)

        // Assert
        XCTAssertEqual(url, "https://hidayah.hasifofficial.com/privacy_policy.html")
    }

    func test_getLanguageFromCode_should_returnLocalisedLanguageName() {
        // Arrange
        let code = "EN"

        // Act
        let name = Constants.getLanguageFromCode(code: code)

        // Assert
        XCTAssertEqual(name, Locale.current.localizedString(forLanguageCode: "en"))
        XCTAssertNotEqual(name, "Unknown")
    }

    func test_getLanguageFromCode_should_returnUnknownForEmptyCode() {
        // Arrange
        let code = ""

        // Act
        let name = Constants.getLanguageFromCode(code: code)

        // Assert
        XCTAssertEqual(name, "Unknown")
    }

    func test_getLanguageFromCode_should_returnUnknownForUnrecognisedCode() {
        // Arrange
        let code = "zz-not-a-language-1234"

        // Act
        let name = Constants.getLanguageFromCode(code: code)

        // Assert
        XCTAssertEqual(name, Locale.current.localizedString(forLanguageCode: code) ?? "Unknown")
    }
}
