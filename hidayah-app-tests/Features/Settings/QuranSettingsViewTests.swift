//
//  QuranSettingsViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class QuranSettingsViewTests: ViewsTestCase {
    private var notifications: FakeNotificationCenter!

    override func setUp() {
        super.setUp()
        resetStorage()
        StubURLProtocol.reset()
        notifications = FakeNotificationCenter()
    }

    private func makeViewModel() -> SettingsViewModel {
        SettingsViewModel(
            surahService: makeStubbedSurahService(),
            scheduler: TrackerNotificationScheduler(center: notifications)
        )
    }

    private func makeHost(_ viewModel: SettingsViewModel) -> ViewHost<some View> {
        sceneHost(
            NavigationStack {
                QuranSettingsView(viewModel: viewModel)
            }
        )
    }

    func test_quranSettingsView_should_showRecitationTranslationAndReading() async {
        // Arrange
        ViewsFixtures.route()
        let viewModel = makeViewModel()

        // Act
        let host = makeHost(viewModel)
        await waitUntil(timeout: 5) { !viewModel.recitationItems.isEmpty }
        host.pump()

        // Assert
        for text in [
            "Quran Settings", "Recitation", "Alafasy", "Translation",
            "English", "Reading Settings"
        ] {
            XCTAssertTrue(host.contains(text), "Missing \(text)")
        }
    }

    func test_quranSettingsView_should_chooseRecitationFromSheet() async {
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

    func test_quranSettingsView_should_chooseTranslationFromSheet() async {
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

    func test_quranSettingsView_should_notOpenSelectionWithoutEditions() async {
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

    func test_quranSettingsView_should_openReadingSettingsSheet() {
        // Arrange
        ViewsFixtures.route()
        let host = makeHost(makeViewModel())

        // Act
        host.tap("Reading Settings")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(host.contains("Arabic Text Size"))
        XCTAssertTrue(host.contains("Reading Mode"))
    }
}
