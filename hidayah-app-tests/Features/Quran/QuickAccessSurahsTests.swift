//
//  QuickAccessSurahsTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class QuickAccessSurahsTests: XCTestCase {
    func test_numbers_should_useDefaults_when_flagMissing() {
        // Arrange & Act
        let numbers = QuickAccessSurahs.numbers(from: nil)

        // Assert
        XCTAssertEqual(numbers, [18, 32, 36, 56, 67])
    }

    func test_numbers_should_useDefaults_when_flagIsNotAList() {
        // Arrange
        let value = JSONValue.object(["surahs": .array([.number(1)])])

        // Act
        let numbers = QuickAccessSurahs.numbers(from: value)

        // Assert
        XCTAssertEqual(numbers, QuickAccessSurahs.defaultNumbers)
    }

    func test_numbers_should_keepOrderFromFlag() {
        // Arrange
        let value = JSONValue.array([.number(67), .number(1), .number(18)])

        // Act
        let numbers = QuickAccessSurahs.numbers(from: value)

        // Assert
        XCTAssertEqual(numbers, [67, 1, 18])
    }

    func test_numbers_should_skipInvalidEntries() {
        // Arrange
        let value = JSONValue.array([
            .number(0), .number(115), .number(2.5), .string("36"), .number(36), .number(36), .null
        ])

        // Act
        let numbers = QuickAccessSurahs.numbers(from: value)

        // Assert
        XCTAssertEqual(numbers, [36])
    }

    func test_numbers_should_beEmpty_when_flagIsEmptyList() {
        // Arrange & Act
        let numbers = QuickAccessSurahs.numbers(from: .array([]))

        // Assert
        XCTAssertTrue(numbers.isEmpty)
    }

    func test_quickAccessSurahs_should_pickSurahsInGivenOrder() {
        // Arrange
        let surahs = [1, 18, 36, 67].map { VMFixtures.surah($0, "Surah \($0)") }

        // Act
        let picked = surahs.quickAccessSurahs([67, 2, 18])

        // Assert
        XCTAssertEqual(picked.map(\.number), [67, 18])
    }
}
