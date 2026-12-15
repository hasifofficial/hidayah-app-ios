//
//  MushafViewModelZoomTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class MushafViewModelZoomTests: XCTestCase {
    private func makeViewModel() -> MushafViewModel {
        let viewModel = MushafViewModel(
            surahNumber: 2,
            loader: FakeMushafLoader(),
            catalog: SurahCatalog(cacheURL: nil),
            store: makeInMemoryStore()
        )
        viewModel.loadIfNeeded()
        return viewModel
    }

    func test_zoom_should_scaleAndKeepAnchor() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.zoom(by: 2, around: CGPoint(x: 0.8, y: 0.2))

        // Assert
        XCTAssertEqual(viewModel.zoomScale, 2)
        XCTAssertTrue(viewModel.isZoomed)
        XCTAssertEqual(viewModel.zoomAnchor, CGPoint(x: 0.8, y: 0.2))
    }

    func test_zoom_should_stopAtMaximum() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.zoom(by: 3, around: .zero)
        viewModel.zoom(by: 3, around: .zero)

        // Assert
        XCTAssertEqual(viewModel.zoomScale, MushafViewModel.maxZoom)
    }

    func test_zoom_should_snapToFit_when_nearlyZoomedOut() {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.zoom(by: 2, around: .zero)

        // Act
        viewModel.zoom(by: 0.53, around: .zero)

        // Assert
        XCTAssertEqual(viewModel.zoomScale, 1)
        XCTAssertFalse(viewModel.isZoomed)
    }

    func test_zoom_should_neverGoBelowFit() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.zoom(by: 0.3, around: CGPoint(x: 2, y: -1))

        // Assert
        XCTAssertEqual(viewModel.zoomScale, 1)
        XCTAssertEqual(viewModel.zoomAnchor, CGPoint(x: 1, y: 0))
    }

    func test_toggleZoom_should_zoomAroundTappedPoint() {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.readingArea = CGRect(x: 0, y: 100, width: 400, height: 800)

        // Act
        viewModel.toggleZoom(atGlobal: CGPoint(x: 300, y: 300))

        // Assert
        XCTAssertEqual(viewModel.zoomScale, MushafViewModel.doubleTapZoom)
        XCTAssertEqual(viewModel.zoomAnchor.x, 0.75, accuracy: 0.0001)
        XCTAssertEqual(viewModel.zoomAnchor.y, 0.25, accuracy: 0.0001)
    }

    func test_toggleZoom_should_zoomOut_when_zoomed() {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.zoom(by: 3, around: .zero)

        // Act
        viewModel.toggleZoom(atGlobal: .zero)

        // Assert
        XCTAssertEqual(viewModel.zoomScale, 1)
    }

    func test_turningPage_should_zoomOut() {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.zoom(by: 2, around: .zero)

        // Act
        viewModel.jump(toPage: 3)

        // Assert
        XCTAssertFalse(viewModel.isZoomed)
        XCTAssertEqual(viewModel.currentPage, 3)
    }
}
