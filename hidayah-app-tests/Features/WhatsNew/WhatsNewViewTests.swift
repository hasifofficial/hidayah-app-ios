//
//  WhatsNewViewTests.swift
//  hidayah-app-tests
//
//  WhatsNewView, presented as a sheet so its dismiss can be observed.
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
private final class WhatsNewSheetState: ObservableObject {
    @Published var isPresented = true
}

/// Three pages, so paging can be tested; the app's own fallback has one.
/// They share the one bundled illustration, so no test touches the network.
private let testRelease = WhatsNewRelease(
    version: "test-1.0",
    features: [
        WhatsNewFeature(illustration: "WhatsNewPerformance", titleKey: "A Fresh New Look", bodyKey: "First page"),
        WhatsNewFeature(illustration: "WhatsNewPerformance", titleKey: "Find the Qibla", bodyKey: "Second page"),
        WhatsNewFeature(illustration: "WhatsNewPerformance", titleKey: "Make Up Missed Fasts", bodyKey: "Third page")
    ]
)

private struct WhatsNewHarness: View {
    @ObservedObject var state: WhatsNewSheetState

    var body: some View {
        Color.clear
            .sheet(isPresented: $state.isPresented) {
                WhatsNewView(release: testRelease)
            }
    }
}

@MainActor
final class WhatsNewViewTests: ViewsTestCase {
    private var pageCount: Int { testRelease.features.count }

    override func setUp() {
        super.setUp()
        resetStorage()
    }

    private func present(_ state: WhatsNewSheetState) -> ViewHost<WhatsNewHarness> {
        let host = sceneHost(
            WhatsNewHarness(state: state),
            size: CGSize(width: 402, height: 874)
        )
        host.pump(0.8)
        return host
    }

    func test_whatsNewView_should_showFirstFeature() {
        // Arrange
        let state = WhatsNewSheetState()

        // Act
        let host = present(state)

        // Assert
        XCTAssertTrue(host.contains("What’s New"))
        XCTAssertTrue(host.contains("A Fresh New Look"))
        XCTAssertTrue(host.contains("Feature 1 of \(pageCount)"))
        XCTAssertTrue(host.contains("Skip"))
    }

    func test_whatsNewView_should_markReleaseSeen_when_shown() {
        // Arrange
        let state = WhatsNewSheetState()

        // Act
        _ = present(state)

        // Assert
        XCTAssertFalse(testRelease.isUnseen)
    }

    func test_whatsNewView_should_moveToNextFeature_when_nextTapped() {
        // Arrange
        let state = WhatsNewSheetState()
        let host = present(state)

        // Act
        host.tap("Next")
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("Feature 2 of \(pageCount)"))
        XCTAssertTrue(state.isPresented)
    }

    func test_whatsNewView_should_offerGetStartedOnLastFeature() {
        // Arrange
        let state = WhatsNewSheetState()
        let host = present(state)

        // Act
        for _ in 1..<pageCount {
            host.tap("Next")
            host.pump(0.4)
        }

        // Assert
        XCTAssertTrue(host.contains("Feature \(pageCount) of \(pageCount)"))
        XCTAssertTrue(host.contains("Get Started"))
        XCTAssertFalse(host.contains("Skip"))
    }

    func test_whatsNewView_should_dismiss_when_getStartedTapped() {
        // Arrange
        let state = WhatsNewSheetState()
        let host = present(state)
        for _ in 1..<pageCount {
            host.tap("Next")
            host.pump(0.4)
        }

        // Act
        host.tap("Get Started")
        host.pump(0.8)

        // Assert
        XCTAssertFalse(state.isPresented)
    }

    func test_whatsNewView_should_dismiss_when_skipTapped() {
        // Arrange
        let state = WhatsNewSheetState()
        let host = present(state)

        // Act
        host.tap("Skip")
        host.pump(0.8)

        // Assert
        XCTAssertFalse(state.isPresented)
    }
}
