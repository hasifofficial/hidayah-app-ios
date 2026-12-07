//
//  PrayerSetupViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class PrayerSetupViewModelTests: XCTestCase {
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

    private func makeSUT(allowed: Bool = true) -> PrayerSetupViewModel {
        PrayerSetupViewModel(
            settings: PrayerSettingsViewModel(manager: harness.manager, notificationsAllowed: { allowed }),
            requestNotifications: { allowed }
        )
    }

    private var settings: PrayerSettings { harness.manager.settings }

    func test_init_should_startWithNotifications() {
        // Arrange & Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.step, .notifications)
        XCTAssertEqual(sut.steps, [.notifications, .azan, .tone, .shownTimes])
        XCTAssertFalse(sut.canGoBack)
        XCTAssertFalse(settings.hasCompletedSetup)
    }

    func test_turnOnNotifications_should_enableAndMoveToAzan() async {
        // Arrange
        let sut = makeSUT()
        harness.manager.update { $0.notificationsEnabled = false }

        // Act
        await sut.turnOnNotifications()

        // Assert
        XCTAssertTrue(settings.notificationsEnabled)
        XCTAssertEqual(sut.step, .azan)
        XCTAssertTrue(sut.isMovingForward)
        XCTAssertFalse(sut.isNotificationDenied)
    }

    func test_turnOnNotifications_should_stayAndExplain_when_systemSaysNo() async {
        // Arrange
        let sut = makeSUT(allowed: false)

        // Act
        await sut.turnOnNotifications()

        // Assert
        XCTAssertEqual(sut.step, .notifications)
        XCTAssertTrue(sut.isNotificationDenied)
    }

    func test_continueWithoutAccess_should_moveOn_when_systemSaidNo() async {
        // Arrange
        let sut = makeSUT(allowed: false)
        await sut.turnOnNotifications()

        // Act
        sut.continueWithoutAccess()

        // Assert
        XCTAssertEqual(sut.step, .azan)
        XCTAssertTrue(settings.notificationsEnabled)
    }

    func test_skipNotifications_should_skipAzanAndTone() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.skipNotifications()

        // Assert
        XCTAssertFalse(settings.notificationsEnabled)
        XCTAssertEqual(sut.steps, [.notifications, .shownTimes])
        XCTAssertEqual(sut.step, .shownTimes)
        XCTAssertTrue(sut.isLastStep)
    }

    func test_selectTone_should_saveTheTone() async {
        // Arrange
        let sut = makeSUT()
        await sut.turnOnNotifications()
        sut.next()

        // Act
        sut.selectTone(.gentle)

        // Assert
        XCTAssertEqual(sut.step, .tone)
        XCTAssertEqual(settings.messageTone, .gentle)
    }

    func test_setShown_should_hideIsrakAndDhuha() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.setShown(false, for: .israk)
        sut.setShown(false, for: .dhuha)

        // Assert
        XCTAssertTrue(settings.isHidden(.israk))
        XCTAssertTrue(settings.isHidden(.dhuha))
        XCTAssertFalse(sut.isShown(.israk))
    }

    func test_goBack_should_returnToThePreviousStep() async {
        // Arrange
        let sut = makeSUT()
        await sut.turnOnNotifications()

        // Act
        sut.goBack()

        // Assert
        XCTAssertEqual(sut.step, .notifications)
        XCTAssertFalse(sut.isMovingForward)
    }

    func test_next_should_completeSetup_when_onTheLastStep() {
        // Arrange
        let sut = makeSUT()
        sut.skipNotifications()

        // Act
        sut.next()

        // Assert
        XCTAssertTrue(settings.hasCompletedSetup)
        XCTAssertEqual(PrayerTimesViewModel(manager: harness.manager).content, .setUp)
    }
}
