//
//  QadaFastingViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

/// The Qada screen in a navigation stack, as the app shows it.
private struct QadaHarness: View {
    let viewModel: QadaFastingViewModel

    var body: some View {
        NavigationStack { QadaFastingView(viewModel: viewModel) }
    }
}

@MainActor
final class QadaFastingViewTests: ViewsTestCase {
    private var clock: TestClock!
    private var viewModel: QadaFastingViewModel!

    override func setUp() {
        super.setUp()
        resetStorage()
        clock = TestClock(hijriDate(1447, 10, 15))
        viewModel = QadaFastingViewModel(manager: makeQadaManager(clock: clock))
    }

    override func tearDown() {
        viewModel = nil
        clock = nil
        resetStorage()
        super.tearDown()
    }

    private func present() -> ViewHost<QadaHarness> {
        let host = sceneHost(
            QadaHarness(viewModel: viewModel),
            size: CGSize(width: 402, height: 874)
        )
        host.pump(0.6)
        return host
    }

    func test_quickActions_should_showBothButtons_when_fastsAreOwed() {
        // Arrange
        viewModel.saveYear(1447, owedDays: 3)

        // Act
        let host = present()

        // Assert
        XCTAssertTrue(host.contains("Log a Fast"))
        XCTAssertTrue(host.contains("Add Ramadan"))
    }

    func test_logFastButton_should_pushLogFast() {
        // Arrange
        viewModel.saveYear(1447, owedDays: 3)
        let host = present()

        // Act
        host.tap("Log a Fast")
        host.pump(0.6)

        // Assert
        XCTAssertEqual(viewModel.destination, .logFast)
        XCTAssertTrue(host.contains("Day you fasted"))
    }

    func test_addRamadanButton_should_pushAddRamadan() {
        // Arrange
        viewModel.saveYear(1447, owedDays: 3)
        let host = present()

        // Act
        host.tap("Add Ramadan")
        host.pump(0.6)

        // Assert
        XCTAssertEqual(viewModel.destination, .addYear)
        XCTAssertTrue(host.contains("Days you missed"))
    }

    func test_quickActions_should_hideLogFast_when_allMadeUp() {
        // Arrange
        viewModel.saveYear(1447, owedDays: 1)
        _ = viewModel.logFast(on: clock.now)

        // Act
        let host = present()

        // Assert
        XCTAssertFalse(viewModel.canLogFast)
        XCTAssertFalse(host.contains("Log a Fast"))
        XCTAssertTrue(host.contains("Add Ramadan"))
    }

    func test_quickActions_should_notShow_when_noRamadanAdded() {
        // Arrange
        // Nothing saved: the empty state shows its own Add Ramadan button.

        // Act
        let host = present()

        // Assert
        XCTAssertFalse(host.contains("Log a Fast"))
        XCTAssertTrue(host.contains("Add Ramadan"))
    }
}
