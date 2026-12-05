//
//  HaidRulesTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class HaidRulesTests: XCTestCase {
    private let start = utcDate(2026, 11, 1)

    func test_rules_should_useEachMadhabsLimits() {
        // Arrange
        let madhabs = Madhab.allCases

        // Act
        let rules = madhabs.map(HaidRules.rules(for:))

        // Assert
        XCTAssertEqual(rules.map(\.haidMinDays), [1, 3, 0, 1])
        XCTAssertEqual(rules.map(\.haidMaxDays), [15, 10, 15, 15])
        XCTAssertEqual(rules.map(\.nifasMaxDays), [60, 40, 60, 40])
        XCTAssertEqual(rules.map(\.minPurityDays), [15, 15, 15, 13])
    }

    func test_defaultMadhab_should_beShafii() {
        // Arrange
        let expected = Madhab.shafii

        // Act
        let madhab = Madhab.default

        // Assert
        XCTAssertEqual(madhab, expected)
    }

    func test_notices_should_beEmpty_when_haidIsWithinLimits() {
        // Arrange
        let sut = HaidRules.rules(for: .shafii)
        let period = makeHaidPeriod(start: start, days: 7)

        // Act
        let notices = sut.notices(
            for: period,
            lengthInDays: 7,
            cleanDaysSincePrevious: 21,
            previousKind: .haid
        )

        // Assert
        XCTAssertEqual(notices, [])
    }

    func test_notices_should_flagHaidLongerThanMaximum() {
        // Arrange
        let sut = HaidRules.rules(for: .hanafi)
        let period = makeHaidPeriod(start: start, days: 11)

        // Act
        let notices = sut.notices(
            for: period,
            lengthInDays: 11,
            cleanDaysSincePrevious: nil,
            previousKind: nil
        )

        // Assert
        XCTAssertEqual(notices, [.longerThanMaximum(kind: .haid, days: 10)])
    }

    func test_notices_should_flagNifasLongerThanMaximumForItsMadhab() {
        // Arrange
        let shafii = HaidRules.rules(for: .shafii)
        let hanbali = HaidRules.rules(for: .hanbali)
        let period = makeHaidPeriod(.nifas, start: start, days: 45)

        // Act
        let shafiiNotices = shafii.notices(
            for: period,
            lengthInDays: 45,
            cleanDaysSincePrevious: nil,
            previousKind: nil
        )
        let hanbaliNotices = hanbali.notices(
            for: period,
            lengthInDays: 45,
            cleanDaysSincePrevious: nil,
            previousKind: nil
        )

        // Assert
        XCTAssertEqual(shafiiNotices, [])
        XCTAssertEqual(hanbaliNotices, [.longerThanMaximum(kind: .nifas, days: 40)])
    }

    func test_notices_should_flagEndedHaidShorterThanMinimum() {
        // Arrange
        let sut = HaidRules.rules(for: .hanafi)
        let period = makeHaidPeriod(start: start, days: 2)

        // Act
        let notices = sut.notices(
            for: period,
            lengthInDays: 2,
            cleanDaysSincePrevious: nil,
            previousKind: nil
        )

        // Assert
        XCTAssertEqual(notices, [.shorterThanMinimum(days: 3)])
    }

    func test_notices_should_notFlagShortHaid_when_stillOngoing() {
        // Arrange
        let sut = HaidRules.rules(for: .hanafi)
        let period = HaidPeriod(kind: .haid, startDate: start)

        // Act
        let notices = sut.notices(
            for: period,
            lengthInDays: 1,
            cleanDaysSincePrevious: nil,
            previousKind: nil
        )

        // Assert
        XCTAssertEqual(notices, [])
    }

    func test_notices_should_flagShortPurity_when_previousWasHaid() {
        // Arrange
        let sut = HaidRules.rules(for: .shafii)
        let period = makeHaidPeriod(start: start, days: 5)

        // Act
        let notices = sut.notices(
            for: period,
            lengthInDays: 5,
            cleanDaysSincePrevious: 10,
            previousKind: .haid
        )

        // Assert
        XCTAssertEqual(notices, [.purityShorterThanMinimum(days: 15)])
    }

    func test_notices_should_notFlagShortPurity_when_previousWasNifas() {
        // Arrange
        let sut = HaidRules.rules(for: .shafii)
        let period = makeHaidPeriod(start: start, days: 5)

        // Act
        let notices = sut.notices(
            for: period,
            lengthInDays: 5,
            cleanDaysSincePrevious: 10,
            previousKind: .nifas
        )

        // Assert
        XCTAssertEqual(notices, [])
    }
}
