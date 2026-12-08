//
//  HaidEstimatorTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class HaidEstimatorTests: XCTestCase {
    private let sut = HaidEstimator(calendar: utcRamadanCalendar)
    private let shafii = HaidRules.rules(for: .shafii)

    /// Four haid about 29 days apart, the last ending on 8 December 2026.
    private var regularPeriods: [HaidPeriod] {
        [
            makeHaidPeriod(start: utcDate(2026, 9, 7), days: 8),
            makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7),
            makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7),
            makeHaidPeriod(start: utcDate(2026, 12, 2), days: 7)
        ]
    }

    func test_estimate_should_averageCyclesAndShowAWindow() {
        // Arrange
        let today = utcDate(2026, 12, 10)

        // Act
        let state = sut.estimate(periods: regularPeriods, rules: shafii, today: today)

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.cycleLength, 29)
        XCTAssertEqual(estimate.periodLength, 7)
        XCTAssertEqual(estimate.cyclesUsed, 3)
        XCTAssertEqual(estimate.expectedStart, utcStartOfDay(utcDate(2026, 12, 31)))
        XCTAssertEqual(estimate.windowStart, utcStartOfDay(utcDate(2026, 12, 29)))
        XCTAssertEqual(estimate.windowEnd, utcStartOfDay(utcDate(2027, 1, 2)))
    }

    func test_estimate_should_needMorePeriods_when_fewerThanTwoLogged() {
        // Arrange
        let one = [makeHaidPeriod(start: utcDate(2026, 12, 2), days: 7)]
        let today = utcDate(2026, 12, 10)

        // Act
        let withOne = sut.estimate(periods: one, rules: shafii, today: today)
        let withNone = sut.estimate(periods: [], rules: shafii, today: today)

        // Assert
        XCTAssertEqual(withOne, .needsMorePeriods(remaining: 1))
        XCTAssertEqual(withNone, .needsMorePeriods(remaining: 2))
    }

    func test_estimate_should_beOngoing_when_latestPeriodHasNotEnded() {
        // Arrange
        var periods = regularPeriods
        periods.append(HaidPeriod(kind: .haid, startDate: utcStartOfDay(utcDate(2026, 12, 31))))

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2027, 1, 2))

        // Assert
        XCTAssertEqual(state, .ongoing)
    }

    func test_estimate_should_pause_when_fewerThanTwoHaidSinceNifas() {
        // Arrange
        let periods = regularPeriods + [
            makeHaidPeriod(.nifas, start: utcDate(2027, 1, 10), days: 40),
            makeHaidPeriod(start: utcDate(2027, 4, 1), days: 6)
        ]

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2027, 4, 10))

        // Assert
        XCTAssertEqual(state, .pausedAfterNifas(remaining: 1))
    }

    func test_estimate_should_useOnlyHaidSinceNifas() {
        // Arrange
        let periods = regularPeriods + [
            makeHaidPeriod(.nifas, start: utcDate(2027, 1, 10), days: 40),
            makeHaidPeriod(start: utcDate(2027, 4, 1), days: 6),
            makeHaidPeriod(start: utcDate(2027, 5, 3), days: 6)
        ]

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2027, 5, 12))

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.cycleLength, 32)
        XCTAssertEqual(estimate.cyclesUsed, 1)
        XCTAssertEqual(estimate.periodLength, 6)
    }

    func test_estimate_should_leaveOutImplausibleGaps() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 7, 1), days: 7),
            makeHaidPeriod(start: utcDate(2026, 9, 7), days: 7),
            makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7),
            makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7)
        ]

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2026, 11, 12))

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.cycleLength, 29)
        XCTAssertEqual(estimate.cyclesUsed, 2)
    }

    func test_estimate_should_needAnotherPeriod_when_everyGapIsImplausible() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 9, 1), days: 7),
            makeHaidPeriod(start: utcDate(2026, 11, 1), days: 7)
        ]

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2026, 11, 12))

        // Assert
        XCTAssertEqual(state, .needsMorePeriods(remaining: 1))
    }

    func test_estimate_should_widenWindow_when_cyclesVaryByMoreThanAWeek() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 9, 1), days: 6),
            makeHaidPeriod(start: utcDate(2026, 9, 23), days: 6),
            makeHaidPeriod(start: utcDate(2026, 10, 28), days: 6)
        ]

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2026, 11, 5))

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.cycleLength, 29)
        XCTAssertEqual(estimate.windowStart, utcStartOfDay(utcDate(2026, 11, 22)))
        XCTAssertEqual(estimate.windowEnd, utcStartOfDay(utcDate(2026, 11, 30)))
    }

    func test_estimate_should_notStartBeforeMinimumPurity() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 10, 18), days: 10),
            makeHaidPeriod(start: utcDate(2026, 11, 9), days: 10),
            makeHaidPeriod(start: utcDate(2026, 12, 1), days: 10)
        ]

        // Act
        let state = sut.estimate(periods: periods, rules: shafii, today: utcDate(2026, 12, 12))

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        // Ends 10 Dec; 15 clean days means 26 Dec at the earliest.
        XCTAssertEqual(estimate.expectedStart, utcStartOfDay(utcDate(2026, 12, 26)))
        XCTAssertEqual(estimate.windowStart, utcStartOfDay(utcDate(2026, 12, 26)))
    }

    func test_estimate_should_useHanbaliMinimumPurity() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 10, 18), days: 10),
            makeHaidPeriod(start: utcDate(2026, 11, 9), days: 10),
            makeHaidPeriod(start: utcDate(2026, 12, 1), days: 10)
        ]

        // Act
        let state = sut.estimate(
            periods: periods,
            rules: HaidRules.rules(for: .hanbali),
            today: utcDate(2026, 12, 12)
        )

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        // 13 clean days after 10 Dec: 24 Dec at the earliest.
        XCTAssertEqual(estimate.expectedStart, utcStartOfDay(utcDate(2026, 12, 24)))
    }

    func test_estimate_should_beStale_when_threeCyclesPassWithNothingLogged() {
        // Arrange
        let today = utcDate(2027, 3, 5)

        // Act
        let state = sut.estimate(periods: regularPeriods, rules: shafii, today: today)

        // Assert
        XCTAssertEqual(state, .stale)
    }

    // MARK: - Expected end

    private func ongoing(_ kind: BleedingKind = .haid, from start: Date) -> HaidPeriod {
        HaidPeriod(kind: kind, startDate: utcStartOfDay(start))
    }

    func test_expectedEnd_should_addAverageLengthToOngoingStart() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7),
            makeHaidPeriod(start: utcDate(2026, 11, 4), days: 4),
            ongoing(from: utcDate(2026, 12, 3))
        ]

        // Act
        let end = sut.expectedEnd(periods: periods, rules: shafii, today: utcDate(2026, 12, 4))

        // Assert
        // (7 + 4) / 2 rounds to 6 days: 3–8 December.
        XCTAssertEqual(end, utcStartOfDay(utcDate(2026, 12, 8)))
    }

    func test_expectedEnd_should_beNil_when_noFinishedHaidToGoBy() {
        // Arrange
        let periods = [ongoing(from: utcDate(2026, 12, 3))]

        // Act
        let end = sut.expectedEnd(periods: periods, rules: shafii, today: utcDate(2026, 12, 4))

        // Assert
        XCTAssertNil(end)
    }

    func test_expectedEnd_should_beNil_when_nothingIsOngoing() {
        // Act
        let end = sut.expectedEnd(periods: regularPeriods, rules: shafii, today: utcDate(2026, 12, 4))

        // Assert
        XCTAssertNil(end)
    }

    func test_expectedEnd_should_beNil_for_ongoingNifas() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7),
            ongoing(.nifas, from: utcDate(2026, 12, 3))
        ]

        // Act
        let end = sut.expectedEnd(periods: periods, rules: shafii, today: utcDate(2026, 12, 4))

        // Assert
        XCTAssertNil(end)
    }

    func test_expectedEnd_should_beNil_once_theUsualLengthHasPassed() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 11, 4), days: 5),
            ongoing(from: utcDate(2026, 12, 1))
        ]

        // Act
        let onLastDay = sut.expectedEnd(periods: periods, rules: shafii, today: utcDate(2026, 12, 5))
        let dayAfter = sut.expectedEnd(periods: periods, rules: shafii, today: utcDate(2026, 12, 6))

        // Assert
        XCTAssertEqual(onLastDay, utcStartOfDay(utcDate(2026, 12, 5)))
        XCTAssertNil(dayAfter)
    }

    func test_expectedEnd_should_ignoreHaidBeforeTheLastNifas() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 3, 2), days: 9),
            makeHaidPeriod(.nifas, start: utcDate(2026, 6, 1), days: 40),
            makeHaidPeriod(start: utcDate(2026, 11, 4), days: 5),
            ongoing(from: utcDate(2026, 12, 1))
        ]

        // Act
        let end = sut.expectedEnd(periods: periods, rules: shafii, today: utcDate(2026, 12, 2))

        // Assert
        XCTAssertEqual(end, utcStartOfDay(utcDate(2026, 12, 5)))
    }

    func test_expectedEnd_should_stayWithinMadhabMaximum() {
        // Arrange
        let hanafi = HaidRules.rules(for: .hanafi)
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 11, 1), days: 14),
            ongoing(from: utcDate(2026, 12, 1))
        ]

        // Act
        let end = sut.expectedEnd(periods: periods, rules: hanafi, today: utcDate(2026, 12, 2))

        // Assert
        XCTAssertEqual(end, utcStartOfDay(utcDate(2026, 12, 10)))
    }

    // MARK: - Days late

    func test_estimate_should_countDaysLate_when_windowHasPassed() {
        // Arrange
        let today = utcDate(2027, 1, 5)

        // Act
        let state = sut.estimate(periods: regularPeriods, rules: shafii, today: today)

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.daysLate, 3)
    }

    func test_estimate_should_notBeLate_onLastDayOfWindow() {
        // Arrange
        let today = utcDate(2027, 1, 2)

        // Act
        let state = sut.estimate(periods: regularPeriods, rules: shafii, today: today)

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.daysLate, 0)
    }

    // MARK: - Cycle stats

    func test_cycleStats_should_averageAndRangeCycles() {
        // Act
        let stats = sut.cycleStats(periods: regularPeriods)

        // Assert
        XCTAssertEqual(
            stats,
            HaidCycleStats(cycleLength: 29, periodLength: 7, shortestCycle: 28, longestCycle: 29, cyclesUsed: 3)
        )
        XCTAssertEqual(stats?.isIrregular, false)
    }

    func test_cycleStats_should_beNil_when_noFullCycleLogged() {
        // Arrange
        let one = [makeHaidPeriod(start: utcDate(2026, 12, 2), days: 7)]

        // Act
        let stats = sut.cycleStats(periods: one)

        // Assert
        XCTAssertNil(stats)
    }

    func test_cycleStats_should_countOngoingHaidAsACycleStart() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 11, 4), days: 6),
            ongoing(from: utcDate(2026, 12, 4))
        ]

        // Act
        let stats = sut.cycleStats(periods: periods)

        // Assert
        XCTAssertEqual(stats?.cycleLength, 30)
        XCTAssertEqual(stats?.periodLength, 6)
        XCTAssertEqual(stats?.cyclesUsed, 1)
    }

    func test_cycleStats_should_startAfresh_after_nifas() {
        // Arrange
        let periods = regularPeriods + [
            makeHaidPeriod(.nifas, start: utcDate(2027, 1, 10), days: 40),
            makeHaidPeriod(start: utcDate(2027, 4, 1), days: 6)
        ]

        // Act
        let stats = sut.cycleStats(periods: periods)

        // Assert
        XCTAssertNil(stats)
    }

    func test_cycleStats_should_beIrregular_when_cyclesVaryByMoreThanAWeek() {
        // Arrange
        let periods = [
            makeHaidPeriod(start: utcDate(2026, 8, 1), days: 6),
            makeHaidPeriod(start: utcDate(2026, 8, 25), days: 6),
            makeHaidPeriod(start: utcDate(2026, 9, 29), days: 6)
        ]

        // Act
        let stats = sut.cycleStats(periods: periods)

        // Assert
        XCTAssertEqual(stats?.shortestCycle, 24)
        XCTAssertEqual(stats?.longestCycle, 35)
        XCTAssertEqual(stats?.isIrregular, true)
    }
}
