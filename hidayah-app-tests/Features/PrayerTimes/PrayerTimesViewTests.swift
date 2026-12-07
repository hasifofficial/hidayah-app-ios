//
//  PrayerTimesViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

/// The views tick with the real clock, so these use times around now.
@MainActor
final class PrayerTimesViewTests: ViewsTestCase {
    private let phone = CGSize(width: 402, height: 1400)

    override func setUp() {
        super.setUp()
        resetStorage()
    }

    override func tearDown() {
        resetStorage()
        super.tearDown()
    }

    func test_homeCard_should_showNextPrayerAndTheFiveTimes() {
        // Arrange
        let schedule = PrayerSchedule.sample(on: Date())

        // Act
        let host = sceneHost(
            HomePrayerCard(schedule: schedule, hasPlace: true, isRefreshing: false, onOpen: {}),
            size: phone
        )
        host.pump(0.3)

        // Assert
        for text in ["Next prayer", "Fajr", "Dhuhr", "Asr", "Maghrib", "Isha", "Kuala Lumpur"] {
            XCTAssertTrue(host.contains(text), "Missing \(text): \(host.labels())")
        }
    }

    func test_countdown_should_readInWords() {
        // Arrange
        let date = Date().addingTimeInterval(2 * 60 * 60 - 30)

        // Act
        let host = sceneHost(PrayerCountdownText(date: date), size: phone)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(host.contains("in 2 hr"), "\(host.labels())")
    }

    func test_cards_should_showTheZone_when_timesAreJAKIMs() throws {
        // Arrange
        var schedule = PrayerSchedule.sample(on: Date(), placeName: "Subang Jaya")
        schedule.zoneName = "Gombak, Petaling, Sepang"
        let next = try XCTUnwrap(schedule.next(after: Date()))

        // Act
        let home = sceneHost(
            HomePrayerCard(schedule: schedule, hasPlace: true, isRefreshing: false, onOpen: {}),
            size: phone
        )
        home.pump(0.3)
        let homeLabels = home.labels()
        let hero = sceneHost(PrayerHeroCard(schedule: schedule, next: next), size: phone)
        hero.pump(0.3)

        // Assert
        for labels in [homeLabels, hero.labels()] {
            XCTAssertTrue(labels.contains { $0.contains("Gombak, Petaling, Sepang") }, "\(labels)")
            XCTAssertFalse(labels.contains { $0.contains("Subang Jaya") })
        }
    }

    func test_homeCard_should_offerSetUp_when_noPlaceIsSet() {
        // Arrange
        var opened = false

        // Act
        let host = sceneHost(
            HomePrayerCard(schedule: nil, hasPlace: false, isRefreshing: false, onOpen: { opened = true }),
            size: phone
        )
        host.pump(0.3)
        host.tapLast("Set your location to see today’s prayer times.")

        // Assert
        XCTAssertTrue(opened)
    }

    private func setupViewModel(for viewModel: PrayerTimesViewModel) -> PrayerSetupViewModel {
        PrayerSetupViewModel(
            settings: PrayerSettingsViewModel(manager: viewModel.manager, notificationsAllowed: { true }),
            requestNotifications: { true }
        )
    }

    func test_setup_should_askAboutNotificationsFirst() {
        // Arrange
        let harness = PrayerHarness()
        let setup = setupViewModel(for: PrayerTimesViewModel(manager: harness.manager))

        // Act
        let host = sceneHost(PrayerSetupView(viewModel: setup), size: phone)
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("Get Notified for Each Prayer?"), "\(host.labels())")
        XCTAssertTrue(host.contains("Turn On Notifications"))
        XCTAssertTrue(host.contains("Not Now"))
    }

    func test_setup_should_askAboutIsrakAndDhuha() {
        // Arrange
        let harness = PrayerHarness()
        let setup = PrayerSetupViewModel(
            settings: PrayerSettingsViewModel(manager: harness.manager),
            requestNotifications: { true }
        )
        setup.skipNotifications()

        // Act
        let host = sceneHost(PrayerSetupView(viewModel: setup), size: phone)
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("Show Israk and Dhuha?"), "\(host.labels())")
        XCTAssertTrue(host.contains("Show Israk"))
        XCTAssertTrue(host.contains("Show Dhuha"))
        XCTAssertTrue(host.contains("Choose My Location"))
    }

    func test_screen_should_offerLocationAndCity_when_noPlaceIsSet() {
        // Arrange
        let harness = PrayerHarness()
        harness.manager.update { $0.hasCompletedSetup = true }
        let viewModel = PrayerTimesViewModel(manager: harness.manager)

        // Act
        let host = sceneHost(
            NavigationStack {
                PrayerTimesView(
                    viewModel: viewModel,
                    setupViewModel: setupViewModel(for: viewModel),
                    onChoosePlace: {},
                    onOpenSettings: {}
                )
            },
            size: phone
        )
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("Use My Location"), "\(host.labels())")
        XCTAssertTrue(host.contains("Choose a City"))
    }

    func test_screen_should_listEveryTime_when_loaded() async {
        // Arrange
        let harness = PrayerHarness()
        let manager = await harness.makeReadyManager()
        let viewModel = PrayerTimesViewModel(manager: manager, now: { harness.clock.now })

        // Act
        let host = sceneHost(
            NavigationStack {
                PrayerTimesView(
                    viewModel: viewModel,
                    setupViewModel: setupViewModel(for: viewModel),
                    onChoosePlace: {},
                    onOpenSettings: {}
                )
            },
            size: phone
        )
        host.pump(0.4)

        // Assert
        for text in ["Today", "Fajr", "Sunrise", "Israk", "Dhuha", "Dhuhr", "Asr", "Maghrib", "Isha"] {
            XCTAssertTrue(host.contains(text), "Missing \(text): \(host.labels())")
        }
        XCTAssertTrue(host.contains("Fajr notification"))
        XCTAssertFalse(host.contains("Sunrise notification"))
        XCTAssertTrue(host.contains("Prayer data based on Aladhan"))
    }

    func test_screen_should_leaveOutHiddenTimes() async {
        // Arrange
        let harness = PrayerHarness()
        let manager = await harness.makeReadyManager()
        manager.update { $0.setHidden(true, for: .israk) }
        let viewModel = PrayerTimesViewModel(manager: manager, now: { harness.clock.now })

        // Act
        let host = sceneHost(
            NavigationStack {
                PrayerTimesView(
                    viewModel: viewModel,
                    setupViewModel: setupViewModel(for: viewModel),
                    onChoosePlace: {},
                    onOpenSettings: {}
                )
            },
            size: phone
        )
        host.pump(0.4)

        // Assert
        XCTAssertFalse(host.contains("Israk"), "\(host.labels())")
        XCTAssertTrue(host.contains("Dhuha"))
    }

    func test_settings_should_showEverySection() {
        // Arrange
        let viewModel = PrayerSettingsViewModel(manager: PrayerHarness().manager)

        // Act
        let host = sceneHost(
            NavigationStack { PrayerSettingsView(viewModel: viewModel, onOpen: { _ in }) },
            size: phone
        )
        host.pump(0.3)

        // Assert
        for text in ["Location", "Azan & Notifications", "Show Times", "Sunrise", "Israk", "Dhuha", "Method", "Asr Time", "High Latitude Rule", "Adjust Times"] {
            XCTAssertTrue(host.contains(text), "Missing \(text)")
        }
    }

    func test_notificationSettings_should_offerAzanRecordings() {
        // Arrange
        let viewModel = PrayerSettingsViewModel(
            manager: PrayerHarness().manager,
            notificationsAllowed: { false }
        )

        // Act
        let host = sceneHost(
            NavigationStack { PrayerNotificationSettingsView(viewModel: viewModel) },
            size: phone
        )
        host.pump(0.4)

        // Assert
        for text in ["Prayer Notifications", "Mishary Alafasy 1", "Mishary Alafasy 2", "Silent", "Open Settings"] {
            XCTAssertTrue(host.contains(text), "Missing \(text): \(host.labels())")
        }
    }

    func test_remindMeBefore_should_openTheSelectionScreen() throws {
        // Arrange
        let viewModel = PrayerSettingsViewModel(
            manager: PrayerHarness().manager,
            notificationsAllowed: { true }
        )
        let host = sceneHost(
            NavigationStack { PrayerNotificationSettingsView(viewModel: viewModel) },
            size: CGSize(width: 402, height: 874)
        )
        host.pump(0.4)

        // Act
        host.tapLast("Remind Me Before")
        host.pump(until: { host.contains("10 minutes before") })

        // Assert
        for text in ["Off", "5 minutes before", "10 minutes before", "15 minutes before", "30 minutes before"] {
            XCTAssertTrue(host.contains(text), "Missing \(text): \(host.labels())")
        }
        let sheet = try XCTUnwrap(host.controller.presentedViewController?.sheetPresentationController)
        XCTAssertEqual(sheet.detents.count, 1, "Full height only")
    }

    func test_adjustments_should_listEveryTime() {
        // Arrange
        let viewModel = PrayerSettingsViewModel(manager: PrayerHarness().manager)
        viewModel.setAdjustment(2, for: .fajr)

        // Act
        let host = sceneHost(
            NavigationStack { PrayerAdjustmentsView(viewModel: viewModel) },
            size: phone
        )
        host.pump(0.3)

        // Assert
        for text in ["Fajr", "Sunrise", "+2 min", "Reset Adjustments"] {
            XCTAssertTrue(host.contains(text), "Missing \(text): \(host.labels())")
        }
    }
}
