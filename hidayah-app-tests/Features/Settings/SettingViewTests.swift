//
//  SettingViewTests.swift
//  hidayah-app-tests
//

import MessageUI
import SafariServices
import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class SettingsViewTests: ViewsTestCase {
    private static let languageDomain = "com.hasifofficial.simple-quran.tests.settings-language"
    private var notifications: FakeNotificationCenter!

    override func setUp() {
        super.setUp()
        resetStorage()
        StubURLProtocol.reset()
        notifications = FakeNotificationCenter()
        UserDefaults.standard.removePersistentDomain(forName: Self.languageDomain)
    }

    override func tearDown() {
        UserDefaults.standard.removePersistentDomain(forName: Self.languageDomain)
        super.tearDown()
    }

    private func makeViewModel() -> SettingsViewModel {
        SettingsViewModel(
            surahService: makeStubbedSurahService(),
            scheduler: TrackerNotificationScheduler(center: notifications)
        )
    }

    private func makeHost(
        _ viewModel: SettingsViewModel,
        onOpenTrackerSettings: (() -> Void)? = nil,
        onOpenWidgetGuide: (() -> Void)? = nil,
        rakaatFocusMode: Binding<Bool>? = nil,
        languageStore: AppLanguageStore = AppLanguageStore(domain: SettingsViewTests.languageDomain)
    ) -> ViewHost<some View> {
        sceneHost(
            NavigationStack {
                SettingsView(
                    viewModel: viewModel,
                    onOpenTrackerSettings: onOpenTrackerSettings,
                    onOpenWidgetGuide: onOpenWidgetGuide,
                    rakaatFocusMode: rakaatFocusMode,
                    languageStore: languageStore
                )
            }
        )
    }

    func test_settingsView_should_showEverySection() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()

        // Act
        let host = makeHost(viewModel)
        await waitUntil(timeout: 5) { !viewModel.recitationItems.isEmpty }
        host.pump()

        // Assert
        for text in [
            "General", "Theme", "Follow Device", "Language",
            "Quran", "Recitation", "Alafasy", "Translation", "English",
            "Reading Settings", "Istiqamah Tracker", "Tracker Settings",
            "Widgets", "Widget Guide", "Notification", "Al-Kahf Reminder",
            "Istiqamah Reminders", "Support", "Feedback", "What’s New",
            "About Us", "Privacy Policy", "Terms & Condition", "Version "
        ] {
            XCTAssertTrue(host.contains(text), "Missing \(text)")
        }
    }

    func test_settingsView_should_openWhatsNew_when_rowTapped() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)
        await waitUntil(timeout: 5) { !viewModel.recitationItems.isEmpty }
        host.pump()

        // Act
        host.tap("What’s New")
        host.pump(until: { host.contains("Faster and More Reliable") })

        // Assert
        XCTAssertTrue(host.contains("Faster and More Reliable"))
        XCTAssertTrue(host.contains("Feature 1 of \(WhatsNewRelease.current.features.count)"))
    }

    func test_settingsView_should_chooseRecitationFromSheet() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)
        await waitUntil(timeout: 5) { !viewModel.recitationItems.isEmpty }

        // Act
        host.tap("Recitation")
        host.pump(0.6)
        let sheetShown = host.contains("Choose recitation")
        host.tap("Husary")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(sheetShown)
        XCTAssertEqual(viewModel.selectedRecitationName, "Husary")
        XCTAssertTrue(host.contains("Husary"))
    }

    func test_settingsView_should_chooseTranslationFromSheet() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)
        await waitUntil(timeout: 5) { !viewModel.translationItems.isEmpty }

        // Act
        host.tap("Translation")
        host.pump(0.6)
        let sheetShown = host.contains("Choose translation")
        host.tap("Urdu - Jalandhry")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(sheetShown)
        XCTAssertEqual(viewModel.selectedTranslationValue, "ur.jalandhry")
        XCTAssertEqual(viewModel.selectedTranslationName, "Urdu")
    }

    func test_settingsView_should_chooseThemeFromSheet() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)
        host.pump()

        // Act
        host.tap("Theme")
        host.pump(0.6)
        let sheetShown = host.contains("Choose theme")
        host.tap("Dark")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(sheetShown)
        XCTAssertEqual(
            Storage.load(key: .appAppearance) as? String,
            AppAppearance.dark.rawValue
        )
        XCTAssertTrue(host.contains("Dark"))
    }

    func test_settingsView_should_chooseLanguageFromSheet() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()
        let store = AppLanguageStore(domain: Self.languageDomain)
        let host = makeHost(viewModel, languageStore: store)
        host.pump()

        // Act
        host.tap("Language")
        host.pump(0.6)
        let sheetShown = host.contains("Choose language")
        host.tap("Bahasa Melayu")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(sheetShown)
        XCTAssertEqual(store.language, .malay)
        XCTAssertTrue(host.contains("Bahasa Melayu"))
    }

    func test_settingsView_should_notOpenSelectionWithoutEditions() async {
        // Arrange
        ViewsFixtures.route(editions: nil)
        let viewModel = makeViewModel()
        var errors: [String] = []
        viewModel.onError = { errors.append($0) }
        let host = makeHost(viewModel)
        await waitUntil(timeout: 5) { !errors.isEmpty }

        // Act
        host.tap("Recitation")
        host.pump(0.4)

        // Assert
        XCTAssertNil(host.controller.presentedViewController)
        XCTAssertFalse(host.contains("Choose recitation"))
    }

    func test_settingsView_should_openReadingSettingsSheet() {
        // Arrange
        ViewsFixtures.route()
        let host = makeHost(makeViewModel())

        // Act
        host.tap("Reading Settings")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(host.contains("Arabic Text Size"))
    }

    func test_settingsView_should_callNavigationHandlers() {
        // Arrange
        ViewsFixtures.route()
        var trackerOpened = 0
        var guideOpened = 0
        let host = makeHost(
            makeViewModel(),
            onOpenTrackerSettings: { trackerOpened += 1 },
            onOpenWidgetGuide: { guideOpened += 1 }
        )

        // Act
        host.tap("Tracker Settings")
        host.tap("Widget Guide")

        // Assert
        XCTAssertEqual(trackerOpened, 1)
        XCTAssertEqual(guideOpened, 1)
    }

    func test_settingsView_should_saveNotificationToggles() {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)

        // Act
        host.toggleSwitch(at: 0)
        host.toggleSwitch(at: 1)

        // Assert
        XCTAssertFalse(viewModel.allowKahfReminder)
        XCTAssertFalse(viewModel.allowTrackerCheerleader)
        XCTAssertEqual(Storage.load(key: .allowKahfReminder) as? Bool, false)
        XCTAssertEqual(Storage.load(key: .allowTrackerCheerleader) as? Bool, false)
        XCTAssertFalse(notifications.removed.isEmpty)
    }

    func test_settingsView_should_ignoreFeedbackWhenMailUnavailable() throws {
        // Arrange
        try XCTSkipIf(MFMailComposeViewController.canSendMail(), "Mail is configured")
        ViewsFixtures.route()
        let host = makeHost(makeViewModel())

        // Act
        host.tap("Feedback")
        host.pump(0.4)

        // Assert
        XCTAssertNil(host.controller.presentedViewController)
    }

    func test_settingsView_should_ignoreNavigationTapsWithoutHandlers() {
        // Arrange
        ViewsFixtures.route()
        let host = sceneHost(NavigationStack { SettingsView(viewModel: makeViewModel()) })

        // Act
        host.tap("Tracker Settings")
        host.tap("Widget Guide")

        // Assert
        XCTAssertNil(host.controller.presentedViewController)
        XCTAssertTrue(host.contains("Tracker Settings"))
    }

    func test_settingsView_should_hideRakaatSection_when_noFocusBinding() {
        // Arrange
        ViewsFixtures.route()

        // Act
        let host = makeHost(makeViewModel())

        // Assert
        XCTAssertFalse(host.contains("Rakaat Counter"))
        XCTAssertFalse(host.contains("Focus Mode"))
    }

    func test_settingsView_should_toggleRakaatFocusMode() {
        // Arrange
        ViewsFixtures.route()
        var focusMode = true
        let binding = Binding(get: { focusMode }, set: { focusMode = $0 })
        let host = makeHost(makeViewModel(), rakaatFocusMode: binding)
        XCTAssertTrue(host.contains("Rakaat Counter"))
        XCTAssertTrue(host.contains("Focus Mode"))

        // Act
        host.toggleSwitch(at: 0)

        // Assert
        XCTAssertFalse(focusMode)
    }
}
