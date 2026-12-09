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

    func test_needsSetup_should_beTrue_when_setupIsNotDone() {
        // Arrange & Act
        let sut = makeSUT()

        // Assert
        XCTAssertTrue(sut.needsSetup)
    }

    func test_needsSetup_should_beTrue_when_placeWasSetBeforeTheSetupExisted() async {
        // Arrange
        _ = await harness.makeReadyManager(completesSetup: false)

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertTrue(sut.needsSetup)
        XCTAssertEqual(sut.content, harness.manager.schedule.map(PrayerTimesViewModel.Content.times))
    }

    func test_needsSetup_should_beFalse_when_setupIsDone() {
        // Arrange
        harness.manager.update { $0.hasCompletedSetup = true }

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertFalse(sut.needsSetup)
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
        harness.manager.update { $0.hasCompletedSetup = true }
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

    func test_sourceText_should_nameESolat_when_official() async {
        // Arrange
        harness.eSolat.isOnline = true
        _ = await harness.makeReadyManager()

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.sourceText, "Prayer data based on JAKIM e-Solat")
    }

    func test_sourceText_should_nameMUIS_when_officialInSingapore() async {
        // Arrange
        harness.hosted.isOnline = true
        harness.manager.update { $0.hasCompletedSetup = true }
        await harness.manager.usePlace(PrayerFixtures.singapore)

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.sourceText, "Prayer data based on MUIS")
    }

    func test_sourceName_should_appearInSourceText() async {
        // Arrange
        harness.eSolat.isOnline = true
        _ = await harness.makeReadyManager()

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.sourceName, "JAKIM e-Solat")
        XCTAssertTrue(sut.sourceText?.hasSuffix("JAKIM e-Solat") == true)
    }

    func test_sourceURL_should_openESolat_when_official() async {
        // Arrange
        harness.eSolat.isOnline = true
        _ = await harness.makeReadyManager()

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.sourceURL, URL(string: "https://www.e-solat.gov.my"))
    }

    func test_sourceURL_should_openMUIS_when_officialInSingapore() async {
        // Arrange
        harness.hosted.isOnline = true
        harness.manager.update { $0.hasCompletedSetup = true }
        await harness.manager.usePlace(PrayerFixtures.singapore)

        // Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.sourceURL, URL(string: "https://www.muis.gov.sg/resources/islamic-calendar/"))
    }

    func test_sourceURL_should_beNil_when_noTimesYet() {
        // Arrange
        let sut = makeSUT()

        // Act
        let url = sut.sourceURL

        // Assert
        XCTAssertNil(url)
    }

    func test_sourceText_should_followTheShownDay() async {
        // Arrange: e-Solat has no 2027 yet, so Aladhan's days fill in.
        harness.eSolat.isOnline = true
        harness.clock.now = PrayerFixtures.date(31, 10)
        harness.service.result = .success(
            try! JSONDecoder().decode(
                PrayerTimesResponse.self,
                from: Data(PrayerFixtures.calendarJSON([
                    PrayerFixtures.dayJSON(1).replacingOccurrences(of: "2026-12-", with: "2027-01-")
                        .replacingOccurrences(of: "01-12-2026", with: "01-01-2027")
                ]).utf8)
            )
        )
        _ = await harness.makeReadyManager()
        let sut = makeSUT()
        let today = sut.sourceText

        // Act
        sut.goForward()

        // Assert
        XCTAssertEqual(today, "Prayer data based on JAKIM e-Solat")
        XCTAssertEqual(sut.sourceText, "Prayer data based on Aladhan")
    }

    func test_sourceText_should_beNil_when_thereAreNoTimes() {
        // Arrange & Act
        let sut = makeSUT()

        // Assert
        XCTAssertNil(sut.sourceText)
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
