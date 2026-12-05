//
//  HaidManagerTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HaidManagerTests: XCTestCase {
    private var store: HidayahStore!
    private var clock: TestClock!
    private var sut: HaidManager!

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        store = makeInMemoryStore()
        clock = TestClock(utcDate(2026, 12, 5))
        sut = makeHaidManager(store: store, clock: clock)
    }

    override func tearDown() async throws {
        sut = nil
        clock = nil
        store = nil
        resetStorage()
        try await super.tearDown()
    }

    // MARK: - Starting

    func test_start_should_addOngoingPeriodAndPersistIt() {
        // Arrange
        let date = utcDate(2026, 12, 2)

        // Act
        let result = sut.start(.haid, on: date)

        // Assert
        XCTAssertEqual(result, .started)
        XCTAssertEqual(sut.ongoingPeriod?.startDate, utcStartOfDay(date))
        XCTAssertEqual(sut.ongoingPeriod?.kind, .haid)
        XCTAssertEqual(store.loadHaidPeriods().count, 1)
    }

    func test_start_should_refuse_when_aPeriodIsOngoing() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 12, 2))

        // Act
        let result = sut.start(.nifas, on: clock.now)

        // Assert
        XCTAssertEqual(result, .alreadyOngoing)
        XCTAssertEqual(sut.periods.count, 1)
    }

    func test_start_should_refuseFutureDates() {
        // Arrange
        let tomorrow = utcDate(2026, 12, 6)

        // Act
        let result = sut.start(.haid, on: tomorrow)

        // Assert
        XCTAssertEqual(result, .inFuture)
        XCTAssertTrue(sut.periods.isEmpty)
    }

    func test_start_should_refuse_when_itWouldOverlapALoggedPeriod() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 28), days: 3))

        // Act
        let result = sut.start(.haid, on: utcDate(2026, 11, 25))

        // Assert
        XCTAssertEqual(result, .overlapsPeriod)
        XCTAssertEqual(sut.periods.count, 1)
    }

    // MARK: - Ending

    func test_end_should_setLastDayOfTheOngoingPeriod() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 11, 29))

        // Act
        let result = sut.end(on: clock.now)

        // Assert
        XCTAssertEqual(result, .ended)
        XCTAssertNil(sut.ongoingPeriod)
        XCTAssertEqual(sut.periods.first?.endDate, utcStartOfDay(clock.now))
        XCTAssertEqual(sut.lengthInDays(of: sut.periods[0]), 7)
    }

    func test_end_should_refuse_when_beforeTheStart() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 12, 3))

        // Act
        let result = sut.end(on: utcDate(2026, 12, 1))

        // Assert
        XCTAssertEqual(result, .beforeStart)
        XCTAssertNotNil(sut.ongoingPeriod)
    }

    func test_end_should_reportNothingOngoing_when_noPeriodIsOpen() {
        // Arrange
        let date = clock.now

        // Act
        let result = sut.end(on: date)

        // Assert
        XCTAssertEqual(result, .nothingOngoing)
    }

    func test_end_should_refuseFutureDates() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 12, 3))

        // Act
        let result = sut.end(on: utcDate(2026, 12, 7))

        // Assert
        XCTAssertEqual(result, .inFuture)
    }

    // MARK: - Reading

    func test_lengthInDays_should_countToToday_when_ongoing() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 12, 2))

        // Act
        let length = sut.lengthInDays(of: sut.ongoingPeriod!)

        // Assert
        XCTAssertEqual(length, 4)
    }

    func test_periodOn_should_findThePeriodCoveringTheDay() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))

        // Act
        let inside = sut.period(on: utcDate(2026, 11, 10))
        let after = sut.period(on: utcDate(2026, 11, 11))

        // Assert
        XCTAssertNotNil(inside)
        XCTAssertNil(after)
    }

    func test_notices_should_compareWithThePreviousPeriod() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        seed(makeHaidPeriod(start: utcDate(2026, 11, 20), days: 5))

        // Act
        let notices = sut.notices(for: sut.periods[1])

        // Assert
        XCTAssertEqual(notices, [.purityShorterThanMinimum(days: 15)])
    }

    // MARK: - Madhab

    func test_setMadhab_should_changeRulesAndPersist() {
        // Arrange
        let madhab = Madhab.hanafi

        // Act
        sut.setMadhab(madhab)
        let reopened = makeHaidManager(store: store, clock: clock)

        // Assert
        XCTAssertEqual(sut.rules.haidMaxDays, 10)
        XCTAssertEqual(reopened.madhab, .hanafi)
    }

    func test_madhab_should_beShafii_when_neverSet() {
        // Arrange
        let fresh = makeHaidManager(store: store, clock: clock)

        // Act
        let madhab = fresh.madhab

        // Assert
        XCTAssertEqual(madhab, .shafii)
    }

    // MARK: - Reopening

    func test_reopenLatest_should_makeLatestPeriodOngoing_when_withinMaximum() {
        // Arrange
        seed(makeHaidPeriod(.nifas, start: utcDate(2026, 11, 1), days: 20))

        // Act
        let reopened = sut.reopenLatest()

        // Assert
        XCTAssertTrue(reopened)
        XCTAssertEqual(sut.ongoingPeriod?.kind, .nifas)
        XCTAssertEqual(sut.periods.count, 1)
    }

    func test_reopenLatest_should_refuse_when_pastTheMaximum() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 1), days: 7))

        // Act
        let reopened = sut.reopenLatest()

        // Assert
        XCTAssertFalse(reopened)
        XCTAssertNil(sut.reopenablePeriod)
        XCTAssertNil(sut.ongoingPeriod)
    }

    // MARK: - Editing

    func test_save_should_updateAnEditedPeriod() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        var period = sut.periods[0]
        period.endDate = utcDate(2026, 11, 11)

        // Act
        let result = sut.save(period)

        // Assert
        XCTAssertEqual(result, .saved)
        XCTAssertEqual(sut.lengthInDays(of: sut.periods[0]), 8)
        XCTAssertEqual(store.loadHaidPeriods().first?.endDate, utcStartOfDay(utcDate(2026, 11, 11)))
    }

    func test_save_should_refuse_when_endIsBeforeStart() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        var period = sut.periods[0]
        period.endDate = utcDate(2026, 11, 1)

        // Act
        let result = sut.save(period)

        // Assert
        XCTAssertEqual(result, .endBeforeStart)
    }

    func test_save_should_refuse_when_itWouldOverlapAnotherPeriod() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7))
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))
        var period = sut.periods[0]
        period.endDate = utcDate(2026, 11, 5)

        // Act
        let result = sut.save(period)

        // Assert
        XCTAssertEqual(result, .overlapsPeriod)
    }

    func test_delete_should_removeThePeriod() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))

        // Act
        sut.delete(id: sut.periods[0].id)

        // Assert
        XCTAssertTrue(sut.periods.isEmpty)
        XCTAssertTrue(store.loadHaidPeriods().isEmpty)
    }

    // MARK: - Ghusl

    func test_ghuslReminder_should_showAfterEnding_untilAcknowledged() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 11, 29))
        sut.end(on: clock.now)
        let shown = sut.ghuslReminderPeriod

        // Act
        sut.acknowledgeGhusl()

        // Assert
        XCTAssertNotNil(shown)
        XCTAssertNil(sut.ghuslReminderPeriod)
    }

    func test_ghuslReminder_should_notShow_when_endLoggedMoreThanADayLate() {
        // Arrange
        sut.start(.haid, on: utcDate(2026, 11, 25))

        // Act
        sut.end(on: utcDate(2026, 12, 1))

        // Assert
        XCTAssertNil(sut.ghuslReminderPeriod)
    }

    // MARK: - Qada

    func test_ramadanOverlaps_should_countOnlyRamadanDays() {
        // Arrange
        let start = utcRamadanCalendar.addingDays(-6, to: hijriDate(1448, 10, 3))
        seed(makeHaidPeriod(start: start, days: 7))

        // Act
        let overlaps = sut.ramadanOverlaps(for: sut.periods[0])

        // Assert
        XCTAssertEqual(overlaps, [RamadanOverlap(hijriYear: 1448, days: 4)])
    }

    func test_qadaOffers_should_offerRamadanDaysOfAnEndedPeriod() {
        // Arrange
        clock.now = hijriDate(1448, 10, 15)
        seed(makeHaidPeriod(start: hijriDate(1448, 9, 10), days: 6))

        // Act
        let offers = sut.qadaOffers

        // Assert
        XCTAssertEqual(offers.map(\.hijriYear), [1448])
        XCTAssertEqual(offers.map(\.days), [6])
    }

    func test_qadaOffers_should_waitWhileOngoingDuringThatRamadan() {
        // Arrange
        clock.now = hijriDate(1448, 9, 12)
        sut.start(.haid, on: hijriDate(1448, 9, 10))

        // Act
        let offers = sut.qadaOffers

        // Assert
        XCTAssertTrue(offers.isEmpty)
    }

    func test_qadaOffers_should_offer_when_ongoingNifasOutlastsRamadan() {
        // Arrange
        clock.now = hijriDate(1448, 10, 5)
        sut.start(.nifas, on: hijriDate(1448, 9, 20))

        // Act
        let offers = sut.qadaOffers

        // Assert
        XCTAssertEqual(offers.map(\.kind), [.nifas])
        XCTAssertEqual(offers.map(\.hijriYear), [1448])
    }

    func test_addToQada_should_addDaysToOwedAndStopOffering() {
        // Arrange
        clock.now = hijriDate(1448, 10, 15)
        let qada = makeQadaManager(store: store, clock: clock)
        qada.setOwedDays(2, for: 1448)
        seed(makeHaidPeriod(start: hijriDate(1448, 9, 10), days: 6))
        let offer = sut.qadaOffers[0]

        // Act
        sut.addToQada(offer, days: 5)

        // Assert
        XCTAssertEqual(store.loadQadaLedger().year(1448)?.owedDays, 7)
        XCTAssertTrue(sut.qadaOffers.isEmpty)
    }

    func test_skipQadaOffer_should_stopOfferingWithoutChangingQada() {
        // Arrange
        clock.now = hijriDate(1448, 10, 15)
        seed(makeHaidPeriod(start: hijriDate(1448, 9, 10), days: 6))
        let offer = sut.qadaOffers[0]

        // Act
        sut.skipQadaOffer(offer)

        // Assert
        XCTAssertTrue(sut.qadaOffers.isEmpty)
        XCTAssertTrue(store.loadQadaLedger().years.isEmpty)
    }

    // MARK: - Estimate

    func test_estimate_should_useTheCurrentMadhabAndToday() {
        // Arrange
        seed(makeHaidPeriod(start: utcDate(2026, 10, 6), days: 7))
        seed(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))

        // Act
        let state = sut.estimate

        // Assert
        guard case .available(let estimate) = state else {
            return XCTFail("Expected an estimate, got \(state)")
        }
        XCTAssertEqual(estimate.expectedStart, utcStartOfDay(utcDate(2026, 12, 3)))
    }

    // MARK: - Helpers

    private func seed(_ period: HaidPeriod) {
        store.saveHaidPeriod(period)
        sut.reload()
    }

    // MARK: - Adding whole periods

    func test_add_should_savePastPeriod() {
        // Arrange
        let period = makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7)

        // Act
        let result = sut.add(period)

        // Assert
        XCTAssertEqual(result, .saved)
        XCTAssertEqual(store.loadHaidPeriods().map(\.id), [period.id])
    }

    func test_add_should_refuse_when_itOverlapsALoggedPeriod() {
        // Arrange
        sut.add(makeHaidPeriod(start: utcDate(2026, 11, 4), days: 7))

        // Act
        let result = sut.add(makeHaidPeriod(start: utcDate(2026, 11, 8), days: 3))

        // Assert
        XCTAssertEqual(result, .overlapsPeriod)
        XCTAssertEqual(sut.periods.count, 1)
    }

    func test_add_should_refuse_when_itEndsInTheFuture() {
        // Act
        let result = sut.add(makeHaidPeriod(start: utcDate(2026, 12, 3), days: 7))

        // Assert
        XCTAssertEqual(result, .inFuture)
        XCTAssertTrue(sut.periods.isEmpty)
    }

    // MARK: - Settings

    func test_isTrackingEnabled_should_beFalseByDefault() {
        // Act & Assert
        XCTAssertFalse(sut.isTrackingEnabled)
    }

    func test_setTrackingEnabled_should_persistAcrossManagers() {
        // Act
        sut.setTrackingEnabled(true)
        let reloaded = makeHaidManager(store: store, clock: clock)

        // Assert
        XCTAssertTrue(sut.isTrackingEnabled)
        XCTAssertTrue(reloaded.isTrackingEnabled)
    }

    func test_hasCompletedSetup_should_turnTrueOnceMadhabIsSaved() {
        // Arrange
        let before = sut.hasCompletedSetup

        // Act
        sut.setMadhab(.hanbali)
        let reloaded = makeHaidManager(store: store, clock: clock)

        // Assert
        XCTAssertFalse(before)
        XCTAssertTrue(sut.hasCompletedSetup)
        XCTAssertTrue(reloaded.hasCompletedSetup)
        XCTAssertEqual(reloaded.madhab, .hanbali)
    }
}
