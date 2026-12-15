//
//  ReadingBookTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class ReadingBookTests: XCTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
    }

    func test_splitReadingSettings_should_copyQuranValues_when_firstRun() {
        // Arrange
        Storage.save(.quranArabicFontSize, 30.0)
        Storage.save(.quranShowTranslation, false)

        // Act
        ReadingBook.splitReadingSettingsIfNeeded()

        // Assert
        for book in [ReadingBook.mathurat, .hisn] {
            XCTAssertEqual(Storage.load(key: book.arabicFontSizeKey) as? Double, 30)
            XCTAssertEqual(Storage.load(key: book.showTranslationKey) as? Bool, false)
        }
    }

    func test_splitReadingSettings_should_leaveDefaults_when_quranNeverChanged() {
        // Arrange
        // Nothing saved for the Quran.

        // Act
        ReadingBook.splitReadingSettingsIfNeeded()

        // Assert
        XCTAssertNil(Storage.load(key: .mathuratArabicFontSize))
        XCTAssertNil(Storage.load(key: .hisnShowTranslation))
        XCTAssertEqual(Storage.load(key: .hasSplitReadingSettings) as? Bool, true)
    }

    func test_splitReadingSettings_should_runOnce() {
        // Arrange
        ReadingBook.splitReadingSettingsIfNeeded()
        Storage.save(.quranArabicFontSize, 40.0)

        // Act
        ReadingBook.splitReadingSettingsIfNeeded()

        // Assert
        XCTAssertNil(Storage.load(key: .mathuratArabicFontSize))
        XCTAssertNil(Storage.load(key: .hisnArabicFontSize))
    }

    func test_splitReadingSettings_should_keepOwnValue_when_alreadySet() {
        // Arrange
        Storage.save(.quranArabicFontSize, 30.0)
        Storage.save(.mathuratArabicFontSize, 26.0)

        // Act
        ReadingBook.splitReadingSettingsIfNeeded()

        // Assert
        XCTAssertEqual(Storage.load(key: .mathuratArabicFontSize) as? Double, 26)
        XCTAssertEqual(Storage.load(key: .hisnArabicFontSize) as? Double, 30)
    }
}
