//
//  MushafViewModelPageTextTests.swift
//  hidayah-app-tests
//

import CoreText
import UIKit
import XCTest
@testable import hidayah_app

@MainActor
final class MushafViewModelPageTextTests: XCTestCase {
    private func makeViewModel(
        loader: FakeMushafLoader = FakeMushafLoader(),
        fonts: MushafPageFonts = MushafPageFonts(storedFont: { _ in nil })
    ) -> MushafViewModel {
        MushafViewModel(
            surahNumber: 2,
            loader: loader,
            catalog: SurahCatalog(cacheURL: nil),
            store: makeInMemoryStore(),
            fonts: fonts
        )
    }

    func test_pageText_should_beNil_beforeLoading() {
        // Arrange
        let viewModel = makeViewModel()

        // Act & Assert
        XCTAssertNil(viewModel.pageText(2))
    }

    func test_pageText_should_giveLinesAndSurahEnds() throws {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.loadIfNeeded()

        // Assert
        let page = try XCTUnwrap(viewModel.pageText(2))
        XCTAssertEqual(page.lines, MushafFixtures.tajweedLines().lines(onPage: 2))
        XCTAssertEqual(page.endsSurah, [false, false, false])
        XCTAssertTrue(page.centresLines)
        XCTAssertEqual(page.bismillah.map(\.glyphs), ["a", "b"])
        XCTAssertFalse(try XCTUnwrap(viewModel.pageText(3)).centresLines)
    }

    func test_loadIfNeeded_should_exposeError_when_linesFail() {
        // Arrange
        let loader = FakeMushafLoader()
        loader.linesResult = .failure(.missingResource)
        let viewModel = makeViewModel(loader: loader)

        // Act
        viewModel.loadIfNeeded()

        // Assert
        XCTAssertEqual(viewModel.loadError, .missingResource)
        XCTAssertNil(viewModel.layout)
    }

    func test_loadIfNeeded_should_exposeError_when_linesDisagreeWithLayout() {
        // Arrange
        let loader = FakeMushafLoader(lines: MushafTajweedLines(pages: [[.bismillah]]))
        let viewModel = makeViewModel(loader: loader)

        // Act
        viewModel.loadIfNeeded()

        // Assert
        XCTAssertEqual(viewModel.loadError, .corrupt)
    }

    func test_palette_should_followTajweedSetting() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        let byDefault = viewModel.palette(isDark: true)
        viewModel.showsTajweed = false
        let plain = viewModel.palette(isDark: true)

        // Assert
        XCTAssertEqual(byDefault, .dark, "tajweed colours are on by default")
        XCTAssertEqual(plain, .plainDark)
    }

    func test_prepareFont_should_readFontForLater() async throws {
        // Arrange
        let stored = try XCTUnwrap(NSDataAsset(name: MushafTajweedAssets.assetName(forPage: 1))?.data)
        let viewModel = makeViewModel(fonts: MushafPageFonts(storedFont: { _ in stored }))

        // Act
        await viewModel.prepareFont(page: 2, palette: .light)

        // Assert
        XCTAssertEqual(viewModel.font(page: 2, palette: .light, size: 18).map(CTFontGetSize), 18)
    }
}
