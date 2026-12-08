//
//  HaidViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HaidViewModelTests: XCTestCase {
    private var store: HidayahStore!
    private var clock: TestClock!
    private var manager: HaidManager!
    private var sut: HaidViewModel!

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        store = makeInMemoryStore()
        clock = TestClock(utcDate(2026, 12, 5))
        manager = makeHaidManager(store: store, clock: clock)
        sut = HaidViewModel(manager: manager, isQadaAvailable: { true })
    }

    override func tearDown() async throws {
        sut = nil
        manager = nil
        clock = nil
        store = nil
        resetStorage()
        try await super.tearDown()
    }

    // MARK: - Setup

    func test_onAppear_should_presentSetup_when_noMadhabSaved() {
        // Act
        sut.onAppear()

        // Assert
        XCTAssertTrue(sut.isSetupPresented)
    }

    func test_onAppear_should_skipSetup_when_madhabAlreadySaved() {
        // Arrange
        manager.setMadhab(.hanafi)

        // Act
        sut.onAppear()

        // Assert
        XCTAssertFalse(sut.isSetupPresented)
    }

    func test_completeSetup_should_saveMadhabAndDismiss() {
        // Arrange
        sut.onAppear()

        // Act
        sut.completeSetup(madhab: .maliki)

        // Assert
        XCTAssertFalse(sut.isSetupPresented)
        XCTAssertEqual(sut.madhab, .maliki)
        XCTAssertTrue(manager.hasCompletedSetup)
    }

    // MARK: - Status

    func test_status_should_offerStart_when_nothingOngoing() {
        // Act
        let status = sut.status

        // Assert
        XCTAssertNil(status.kind)
        XCTAssertNil(status.progress)
        XCTAssertNil(sut.guidance)
    }

    func test_status_should_countDaysOfOngoingHaid() {
        // Arrange
        _ = sut.start(.haid, on: utcDate(2026, 12, 2))

        // Act
        let status = sut.status

        // Assert
        XCTAssertEqual(status.kind, .haid)
        XCTAssertEqual(
            status.title,
            String(format: NSLocalizedString("haid_status_haid_day", comment: ""), 4)
        )
        XCTAssertNil(status.progress)
        XCTAssertNotNil(sut.guidance)
    }

    func test_status_should_showUsualEnd_when_pastHaidAreLogged() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        _ = sut.start(.haid, on: utcDate(2026, 12, 5))

        // Act
        let status = sut.status

        // Assert
        XCTAssertEqual(
            status.expectedEnd,
            String(format: NSLocalizedString("haid_status_expected_end", comment: ""), sut.dateText(utcStartOfDay(utcDate(2026, 12, 11))))
        )
    }

    func test_status_should_leaveOutUsualEnd_for_aFirstHaid() {
        // Arrange
        _ = sut.start(.haid, on: utcDate(2026, 12, 5))

        // Act
        let status = sut.status

        // Assert
        XCTAssertNil(status.expectedEnd)
    }

    func test_status_should_showProgressThroughNifasMaximum() {
        // Arrange
        _ = sut.start(.nifas, on: utcDate(2026, 11, 6))

        // Act
        let status = sut.status

        // Assert
        XCTAssertEqual(status.kind, .nifas)
        XCTAssertEqual(status.progress ?? 0, 30.0 / 60.0, accuracy: 0.001)
    }

    // MARK: - Logging

    func test_start_should_returnNil_when_started() {
        // Act
        let error = sut.start(.haid, on: utcDate(2026, 12, 3))

        // Assert
        XCTAssertNil(error)
        XCTAssertTrue(sut.isOngoing)
    }

    func test_start_should_returnOverlapError_when_dayIsInALoggedPeriod() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 1), days: 5))

        // Act
        let error = sut.start(.nifas, on: utcDate(2026, 12, 5))

        // Assert
        XCTAssertEqual(error, NSLocalizedString("haid_error_overlap", comment: ""))
    }

    func test_end_should_returnError_when_nothingOngoing() {
        // Act
        let error = sut.end(on: clock.now)

        // Assert
        XCTAssertEqual(error, NSLocalizedString("haid_error_nothing_ongoing", comment: ""))
    }

    func test_save_should_addNewPeriod_when_isNew() {
        // Arrange
        let period = makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7)

        // Act
        let error = sut.save(period, isNew: true)

        // Assert
        XCTAssertNil(error)
        XCTAssertEqual(sut.period(id: period.id)?.endDate, period.endDate)
    }

    func test_save_should_returnError_when_endBeforeStart() {
        // Arrange
        var period = makeHaidPeriod(start: utcDate(2026, 11, 10), days: 3)
        period.endDate = utcStartOfDay(utcDate(2026, 11, 8))

        // Act
        let error = sut.save(period, isNew: true)

        // Assert
        XCTAssertEqual(error, NSLocalizedString("haid_error_end_before_start", comment: ""))
        XCTAssertTrue(manager.periods.isEmpty)
    }

    func test_canBeOngoing_should_beFalse_when_aLaterPeriodExists() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 1), days: 4))

        // Act
        let canBeOngoing = sut.canBeOngoing(periodID: nil, startDate: utcDate(2026, 11, 3))

        // Assert
        XCTAssertFalse(canBeOngoing)
    }

    func test_canBeOngoing_should_beTrue_for_theLatestPeriod() {
        // Arrange
        let period = makeHaidPeriod(start: utcDate(2026, 12, 1), days: 4)
        manager.add(period)

        // Act
        let canBeOngoing = sut.canBeOngoing(periodID: period.id, startDate: period.startDate)

        // Assert
        XCTAssertTrue(canBeOngoing)
    }

    func test_confirmDeletion_should_deletePendingPeriod() {
        // Arrange
        let period = makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7)
        manager.add(period)
        sut.periodPendingDeletion = period

        // Act
        sut.confirmDeletion()

        // Assert
        XCTAssertNil(sut.periodPendingDeletion)
        XCTAssertTrue(manager.periods.isEmpty)
    }

    // MARK: - Ghusl

    func test_showsGhuslReminder_should_beTrueAfterEndingUntilAcknowledged() {
        // Arrange
        _ = sut.start(.haid, on: utcDate(2026, 12, 1))
        _ = sut.end(on: clock.now)
        let shownAfterEnding = sut.showsGhuslReminder

        // Act
        sut.acknowledgeGhusl()

        // Assert
        XCTAssertTrue(shownAfterEnding)
        XCTAssertFalse(sut.showsGhuslReminder)
    }

    func test_ghuslReason_should_nameThePeriodThatEnded() {
        // Arrange
        _ = sut.start(.nifas, on: utcDate(2026, 12, 1))
        let whileOngoing = sut.ghuslReason

        // Act
        _ = sut.end(on: clock.now)

        // Assert
        XCTAssertNil(whileOngoing)
        XCTAssertEqual(sut.ghuslReason, NSLocalizedString("haid_ghusl_reason_nifas", comment: ""))
    }

    // MARK: - Qada

    func test_setQadaDays_should_clampToOwedRange() {
        // Arrange
        let offer = HaidQadaOffer(periodID: UUID(), kind: .haid, hijriYear: 1448, days: 6)

        // Act
        sut.setQadaDays(0, for: offer)
        let low = sut.qadaDays(for: offer)
        sut.setQadaDays(99, for: offer)
        let high = sut.qadaDays(for: offer)

        // Assert
        XCTAssertEqual(low, 1)
        XCTAssertEqual(high, QadaYear.maxOwedDays)
    }

    func test_qadaOffers_should_beEmpty_when_qadaFastingIsOff() {
        // Arrange
        manager.add(makeHaidPeriod(start: hijriDate(1447, 9, 16), days: 7))
        let shownWhenOn = HaidViewModel(manager: manager, isQadaAvailable: { true }).qadaOffers
        sut = HaidViewModel(manager: manager, isQadaAvailable: { false })

        // Act
        let offers = sut.qadaOffers

        // Assert
        XCTAssertFalse(shownWhenOn.isEmpty)
        XCTAssertTrue(offers.isEmpty)
    }

    func test_qadaDays_should_defaultToOfferedDays() {
        // Arrange
        let offer = HaidQadaOffer(periodID: UUID(), kind: .haid, hijriYear: 1448, days: 6)

        // Act
        let days = sut.qadaDays(for: offer)

        // Assert
        XCTAssertEqual(days, 6)
    }

    // MARK: - Estimate

    func test_estimateCard_should_askForMorePeriods_when_onlyOneLogged() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))

        // Act
        let card = sut.estimateCard

        // Assert
        XCTAssertNil(card?.headline)
        XCTAssertEqual(
            card?.detail,
            String(format: NSLocalizedString("haid_estimate_needs_one", comment: ""), 1)
        )
    }

    func test_estimateCard_should_beHidden_while_aPeriodIsOngoing() {
        // Arrange
        _ = sut.start(.haid, on: utcDate(2026, 12, 3))

        // Act
        let card = sut.estimateCard

        // Assert
        XCTAssertNil(card)
    }

    func test_estimateCard_should_showWindowAndCountdown_when_twoPeriodsLogged() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 2), days: 4))

        // Act
        let card = sut.estimateCard

        // Assert
        XCTAssertNotNil(card?.headline)
        XCTAssertEqual(
            card?.countdown,
            String(format: NSLocalizedString("haid_estimate_in_days", comment: ""), 23)
        )
        XCTAssertEqual(card?.mayFallInRamadan, false)
    }

    func test_estimateCard_should_flagRamadan_when_windowTouchesIt() {
        // Arrange
        let expected = hijriDate(1448, 9, 2)
        let lastStart = utcRamadanCalendar.addingDays(-28, to: expected)
        clock.now = utcRamadanCalendar.addingDays(10, to: lastStart)
        manager.add(makeHaidPeriod(start: utcRamadanCalendar.addingDays(-28, to: lastStart), days: 5))
        manager.add(makeHaidPeriod(start: lastStart, days: 5))

        // Act
        let card = sut.estimateCard

        // Assert
        XCTAssertEqual(card?.mayFallInRamadan, true)
    }

    func test_estimateCard_should_showDaysLate_when_windowHasPassed() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 10, 7), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        // Window is 30 Nov – 4 Dec; today is 5 Dec.

        // Act
        let card = sut.estimateCard

        // Assert
        XCTAssertEqual(card?.isLate, true)
        XCTAssertEqual(card?.countdown, NSLocalizedString("haid_estimate_late_one", comment: ""))
        XCTAssertNil(card?.detail)
    }

    // MARK: - Stats

    func test_statsCard_should_beHidden_when_noFullCycleLogged() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))

        // Act
        let card = sut.statsCard

        // Assert
        XCTAssertNil(card)
    }

    func test_statsCard_should_showOnlyAverages_when_oneCycleLogged() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 2), days: 3))

        // Act
        let card = sut.statsCard

        // Assert
        XCTAssertEqual(card?.tiles.map(\.value), [HaidViewModel.daysText(28), HaidViewModel.daysText(5)])
    }

    func test_statsCard_should_showRangeAndRegularity_when_twoOrMoreCyclesLogged() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        manager.add(makeHaidPeriod(start: utcDate(2026, 12, 2), days: 3))

        // Act
        let card = sut.statsCard

        // Assert
        XCTAssertEqual(card?.tiles.count, 4)
        XCTAssertEqual(
            card?.tiles[2].value,
            String(format: NSLocalizedString("haid_stats_range_value", comment: ""), 28, 29)
        )
        XCTAssertEqual(card?.tiles[3].value, NSLocalizedString("haid_stats_regular", comment: ""))
    }

    // MARK: - History

    func test_history_should_listNewestFirst() {
        // Arrange
        let older = makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7)
        let newer = makeHaidPeriod(start: utcDate(2026, 12, 2), days: 4)
        manager.add(older)
        manager.add(newer)

        // Act
        let history = sut.history

        // Assert
        XCTAssertEqual(history.map(\.id), [newer.id, older.id])
        XCTAssertEqual(history.first?.detail, "\(HaidViewModel.kindName(.haid)) · \(HaidViewModel.daysText(4))")
    }

    func test_history_should_flagPeriodsWithNotices() {
        // Arrange
        manager.add(makeHaidPeriod(start: utcDate(2026, 11, 1), days: 20))

        // Act
        let row = sut.history.first

        // Assert
        XCTAssertEqual(row?.hasNotice, true)
    }
}
