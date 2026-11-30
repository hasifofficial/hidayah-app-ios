//
//  PrayerTimesViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class PrayerTimesViewModelTests: XCTestCase {
    private var harness: PrayerHarness!

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        harness = PrayerHarness()
    }

    override func tearDown() async throws {
        harness = nil
        resetStorage()
        try await super.tearDown()
    }

    private func makeSUT() -> PrayerTimesViewModel {
        PrayerTimesViewModel(manager: harness.manager, now: { self.harness.clock.now })
    }

    func test_content_should_askForSetUp_when_noPlaceIsSet() {
        // Arrange & Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.content, .setUp)
    }

    func test_content_should_showTimes_when_loaded() async {
        // Arrange
        _ = await harness.makeReadyManager()

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.content, harness.manager.schedule.map(PrayerTimesViewModel.Content.times))
    }

    func test_content_should_beUnavailable_when_firstDownloadFails() async {
        // Arrange
        harness.service.result = .failure(RequestError.noResponse)
        await harness.manager.usePlace(PrayerFixtures.place)

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.content, .unavailable)
        XCTAssertNotNil(sut.problemText)
    }

    func test_days_should_stopAtTheEndsOfTheTimetable() async {
        // Arrange
        harness.service.result = .success(PrayerFixtures.response(days: 1...3))
        _ = await harness.makeReadyManager()
        let sut = makeSUT()

        // Act
        sut.goForward()
        sut.goForward()

        // Assert
        XCTAssertEqual(sut.dayOffset, 1)
        XCTAssertEqual(sut.dayTitle, "Tomorrow")
        XCTAssertEqual(sut.shownDay?.dayKey, "2026-12-03")
        XCTAssertFalse(sut.canGoForward)
        XCTAssertTrue(sut.canGoBack)
    }

    func test_toggleNotification_should_muteOnePrayer() async {
        // Arrange
        _ = await harness.makeReadyManager()
        let sut = makeSUT()

        // Act
        sut.toggleNotification(for: .asr)

        // Assert
        XCTAssertEqual(Prayer.obligatory.filter(sut.notifies), [.fajr, .dhuhr, .maghrib, .isha])
    }

    func test_toggleNotification_should_turnOnOnlyThatPrayer_when_allAreOff() async {
        // Arrange
        let manager = await harness.makeReadyManager()
        manager.update { $0.notificationsEnabled = false }
        let sut = makeSUT()

        // Act
        sut.toggleNotification(for: .fajr)

        // Assert
        XCTAssertEqual(Prayer.obligatory.filter(sut.notifies), [.fajr])
    }
}
