//
//  MathuratSettingsViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class MathuratSettingsViewTests: ViewsTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
    }

    private func makeViewModel() -> MathuratViewModel {
        MathuratViewModel(
            loader: FakeMathuratLoader(),
            store: Storage.userDefaults,
            defaultLanguage: .english
        )
    }

    private func makeHost(_ viewModel: MathuratViewModel) -> ViewHost<some View> {
        sceneHost(
            NavigationStack {
                MathuratSettingsView(viewModel: viewModel)
            }
        )
    }

    func test_mathuratSettingsView_should_showEditionTranslationAndReading() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        let host = makeHost(viewModel)
        host.pump()

        // Assert
        for text in [
            "Al-Mathurat Settings", "Edition", "Al-Mathurat Sughra",
            "Translation", "English", "Reading Settings",
        ] {
            XCTAssertTrue(host.contains(text), "Missing \(text)")
        }
    }

    func test_mathuratSettingsView_should_chooseEditionFromSheet() {
        // Arrange
        let viewModel = makeViewModel()
        let host = makeHost(viewModel)
        host.pump()

        // Act
        host.tap("Edition")
        host.pump(0.6)
        let sheetShown = host.contains("Choose edition")
        host.tap("Al-Mathurat Kubra")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(sheetShown)
        XCTAssertEqual(viewModel.edition, .kubra)
        XCTAssertEqual(MathuratEdition.saved(), .kubra)
    }

    func test_mathuratSettingsView_should_chooseTranslationFromSheet() {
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
        XCTAssertEqual(MathuratLanguage.saved(fallback: .english), .malay)
    }

    func test_mathuratSettingsView_should_openMathuratReadingSettings() {
        // Arrange
        let host = makeHost(makeViewModel())
        host.pump()

        // Act
        host.tap("Reading Settings")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(host.contains("Arabic Text Size"))
        XCTAssertTrue(host.contains("Show Translation"))
        XCTAssertFalse(host.contains("Show Notes"))
        XCTAssertFalse(host.contains("Reading Mode"))
    }
}
