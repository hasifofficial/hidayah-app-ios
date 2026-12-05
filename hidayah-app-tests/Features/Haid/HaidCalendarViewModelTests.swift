//
//  HaidCalendarViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HaidCalendarViewModelTests: XCTestCase {
    private var clock: TestClock!
    private var manager: HaidManager!
    private var sut: HaidCalendarViewModel!

    /// Weeks start on Monday so the grid doesn't depend on the test
    /// machine's region.
    private let monday = 2

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        clock = TestClock(utcDate(2026, 12, 5))
        manager = makeHaidManager(clock: clock)
        sut = HaidCalendarViewModel(haid: HaidViewModel(manager: manager), firstWeekday: monday)
    }

    override func tearDown() async throws {
        sut = nil
        manager = nil
        clock = nil
        resetStorage()
        try await super.tearDown()
    }

    private func day(_ date: Date) -> HaidCalendarViewModel.Day {
        let start = utcStartOfDay(date)
        return sut.days.first { $0.date == start }!
    }

    // MARK: - Grid

    func test_days_should_coverWholeWeeksOfTheMonth() {
        // Act
        let days = sut.days

        // Assert
        XCTAssertEqual(days.count, 35)
        XCTAssertEqual(days.first?.date, utcStartOfDay(utcDate(2026, 11, 30)))
        XCTAssertEqual(days.first?.isInMonth, false)
        XCTAssertEqual(days.last?.date, utcStartOfDay(utcDate(2027, 1, 3)))
        XCTAssertEqual(days.filter(\.isInMonth).count, 31)
    }

    func test_days_should_markTodayAndFutureDays() {
        // Act
        let today = day(utcDate(2026, 12, 5))
        let tomorrow = day(utcDate(2026, 12, 6))

        // Assert
        XCTAssertTrue(today.isToday)
        XCTAssertFalse(today.isFuture)
        XCTAssertTrue(tomorrow.isFuture)
    }

    func test_days_should_fillLoggedDaysUpToToday() {
        // Arrange
        manager.start(.haid, on: utcDate(2026, 12, 3))

        // Act & Assert
        XCTAssertNil(day(utcDate(2026, 12, 2)).kind)
        XCTAssertEqual(day(utcDate(2026, 12, 3)).kind, .haid)
        XCTAssertEqual(day(utcDate(2026, 12, 5)).kind, .haid)
        XCTAssertNil(day(utcDate(2026, 12, 6)).kind)
    }

    func test_days_should_fillPeriodCrossingIntoTheMonth() {
        // Arrange
        manager.add(makeHaidPeriod(.nifas, start: utcDate(2026, 11, 20), days: 12))

        // Act & Assert
        XCTAssertEqual(day(utcDate(2026, 11, 30)).kind, .nifas)
        XCTAssertEqual(day(utcDate(2026, 12, 1)).kind, .nifas)
        XCTAssertNil(day(utcDate(2026, 12, 2)).kind)
    }

    func test_days_should_markExpectedWindow() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 2), days: 4))

        // Act
        let expected = sut.days.filter(\.isExpected).map(\.date)

        // Assert
        XCTAssertEqual(expected, (28...31).map { utcStartOfDay(utcDate(2026, 12, $0)) } + [utcStartOfDay(utcDate(2027, 1, 1))])
    }

    func test_days_should_dashRestOfOngoingHaidUntilUsualEnd() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 5))
        manager.start(.haid, on: utcDate(2026, 12, 4))

        // Act
        let expected = sut.days.filter(\.isExpected).map(\.date)

        // Assert
        // 5 days from 4 December ends on the 8th; today (the 5th) is filled.
        XCTAssertEqual(expected, (6...8).map { utcStartOfDay(utcDate(2026, 12, $0)) })
        XCTAssertEqual(day(utcDate(2026, 12, 5)).kind, .haid)
    }

    func test_days_should_markRamadan() {
        // Arrange
        clock.now = hijriDate(1448, 9, 15)
        sut = HaidCalendarViewModel(haid: HaidViewModel(manager: manager), firstWeekday: monday)

        // Act
        let firstOfRamadan = day(hijriDate(1448, 9, 1))
        let dayBefore = day(utcRamadanCalendar.addingDays(-1, to: hijriDate(1448, 9, 1)))

        // Assert
        XCTAssertTrue(firstOfRamadan.isRamadan)
        XCTAssertFalse(dayBefore.isRamadan)
    }

    // MARK: - Month

    func test_canShowNextMonth_should_beFalse_when_showingThisMonthWithNoEstimate() {
        // Act & Assert
        XCTAssertFalse(sut.canShowNextMonth)
    }

    func test_canShowNextMonth_should_beTrue_when_showingAnEarlierMonth() {
        // Arrange
        sut.showPreviousMonth()

        // Act & Assert
        XCTAssertTrue(sut.canShowNextMonth)
        XCTAssertEqual(sut.month, utcStartOfDay(utcDate(2026, 11, 1)))
    }

    func test_canShowNextMonth_should_beTrue_when_expectedWindowRunsIntoNextMonth() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 2), days: 4))

        // Act & Assert
        XCTAssertTrue(sut.canShowNextMonth)
    }

    func test_weekdaySymbols_should_startOnFirstWeekday() {
        // Arrange
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = monday

        // Act
        let symbols = sut.weekdaySymbols

        // Assert
        XCTAssertEqual(symbols.count, 7)
        XCTAssertEqual(symbols.first, calendar.veryShortStandaloneWeekdaySymbols[1])
    }

    func test_monthPeriods_should_includePeriodsTouchingTheMonth() {
        // Arrange
        let crossing = makeHaidPeriod(start: utcDate(2026, 11, 28), days: 6)
        let earlier = makeHaidPeriod(start: utcDate(2026, 10, 30), days: 5)
        manager.add(earlier)
        manager.add(crossing)

        // Act
        let december = sut.monthPeriods.map(\.id)
        sut.showPreviousMonth()
        let november = sut.monthPeriods.map(\.id)

        // Assert
        XCTAssertEqual(december, [crossing.id])
        XCTAssertEqual(november, [earlier.id, crossing.id])
    }

    // MARK: - Actions

    func test_actions_should_beEmpty_for_futureDays() {
        // Act
        let actions = sut.actions(for: day(utcDate(2026, 12, 10)))

        // Assert
        XCTAssertTrue(actions.isEmpty)
    }

    func test_actions_should_offerStartAndLog_for_anEmptyDayAfterEverything() {
        // Act
        let actions = sut.actions(for: day(utcDate(2026, 12, 2)))

        // Assert
        XCTAssertEqual(actions, [.start(.haid), .start(.nifas), .logPast])
    }

    func test_actions_should_offerOnlyLog_for_anEmptyDayBeforeALaterPeriod() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 2), days: 3))

        // Act
        let actions = sut.actions(for: day(utcDate(2026, 12, 1)))

        // Assert
        XCTAssertEqual(actions, [.logPast])
    }

    func test_actions_should_offerEndAndEdit_for_aDayOfTheOngoingPeriod() {
        // Arrange
        manager.start(.haid, on: utcDate(2026, 12, 2))
        let id = manager.ongoingPeriod!.id

        // Act
        let actions = sut.actions(for: day(utcDate(2026, 12, 3)))

        // Assert
        XCTAssertEqual(actions, [.endHere, .edit(id)])
    }

    func test_actions_should_offerOnlyEdit_for_aDayOfAnEndedPeriod() {
        // Arrange
        let period = makeHaidPeriod(start: utcDate(2026, 12, 1), days: 3)
        manager.add(period)

        // Act
        let actions = sut.actions(for: day(utcDate(2026, 12, 2)))

        // Assert
        XCTAssertEqual(actions, [.edit(period.id)])
    }

    func test_perform_should_openEditorForLogPast() {
        // Arrange
        let target = day(utcDate(2026, 12, 1))

        // Act
        let result = sut.perform(.logPast, on: target)

        // Assert
        XCTAssertEqual(result, .success(.add(startDate: target.date)))
    }

    func test_perform_should_endOngoingPeriodOnThatDay() {
        // Arrange
        manager.start(.haid, on: utcDate(2026, 12, 1))

        // Act
        let result = sut.perform(.endHere, on: day(utcDate(2026, 12, 4)))

        // Assert
        XCTAssertEqual(result, .success(nil))
        XCTAssertEqual(manager.periods.first?.endDate, utcStartOfDay(utcDate(2026, 12, 4)))
    }

    func test_perform_should_fail_when_startOverlapsAPeriod() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 1), days: 5))

        // Act
        let result = sut.perform(.start(.haid), on: day(utcDate(2026, 12, 3)))

        // Assert
        XCTAssertEqual(
            result,
            .failure(HaidCalendarViewModel.CalendarError(message: NSLocalizedString("haid_error_overlap", comment: "")))
        )
    }
}
