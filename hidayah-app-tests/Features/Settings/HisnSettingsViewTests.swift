//
//  HisnSettingsViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class HisnSettingsViewTests: ViewsTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
    }

    private func makeViewModel() -> HisnulMuslimViewModel {
        HisnulMuslimViewModel(
            loader: FakeHisnLoader(),
            store: Storage.userDefaults,
            bookmarkStore: makeInMemoryStore(),
            defaultLanguage: .english
        )
    }

    private func makeHost(_ viewModel: HisnulMuslimViewModel) -> ViewHost<some View> {
        sceneHost(
            NavigationStack {
                HisnSettingsView(viewModel: viewModel)
            }
        )
    }

    func test_hisnSettingsView_should_showTranslationAndReading() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        let host = makeHost(viewModel)
        host.pump()

        // Assert
        for text in ["Hisnul Muslim Settings", "Translation", "English", "Reading Settings"] {
            XCTAssertTrue(host.contains(text), "Missing \(text)")
        }
    }

    func test_hisnSettingsView_should_chooseTranslationFromSheet() {
        // Arrange
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)
        host.pump()

        // Act
        host.tap("Translation")
        host.pump(0.6)
        let sheetShown = host.contains("Choose translation")
        host.tap("Bahasa Melayu")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(sheetShown)
        XCTAssertEqual(viewModel.language, .malay)
        XCTAssertEqual(HisnLanguage.saved(fallback: .english), .malay)
    }

    func test_hisnSettingsView_should_openHisnReadingSettings() {
        // Arrange
        Storage.save(.hisnArabicFontSize, 34.0)
        let host = makeHost(makeViewModel())
        host.pump()

        // Act
        host.tap("Reading Settings")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(host.contains("34 pt"))
        XCTAssertFalse(host.contains("Show Notes"))
    }
}
