//
//  MushafTajweedFontsTests.swift
//  hidayah-app-tests
//

import CoreText
import UIKit
import XCTest
@testable import hidayah_app

final class MushafTajweedFontsTests: XCTestCase {
    private func paletteIndices(_ font: Data, count: Int) -> [Int] {
        let bytes = [UInt8](font)
        return (0..<count).map { Int(bytes[40 + 2 * $0]) << 8 | Int(bytes[41 + 2 * $0]) }
    }

    // MARK: Palettes

    func test_font_should_moveDarkPaletteToFront() throws {
        // Arrange
        let font = MushafFixtures.fontWithPalettes(3)

        // Act
        let dark = try XCTUnwrap(MushafTajweedFontData.font(font, using: .dark))

        // Assert
        XCTAssertEqual(paletteIndices(dark, count: 3), [10, 0, 20])
        XCTAssertEqual(dark.count, font.count)
    }

    func test_font_should_keepFont_when_paletteIsLight() {
        // Arrange
        let font = MushafFixtures.fontWithPalettes(3)

        // Act
        let light = MushafTajweedFontData.font(font, using: .light)

        // Assert
        XCTAssertEqual(light, font)
    }

    func test_font_should_returnNil_when_paletteIsMissing() {
        // Arrange
        let font = MushafFixtures.fontWithPalettes(1)

        // Act & Assert
        XCTAssertNil(MushafTajweedFontData.font(font, using: .dark))
    }

    func test_font_should_returnNil_when_dataIsNotAFont() {
        // Arrange
        let junk = Data("not a font".utf8)

        // Act & Assert
        XCTAssertNil(MushafTajweedFontData.font(junk, using: .light))
    }

    func test_inflate_should_undoDeflate() {
        // Arrange
        let font = MushafFixtures.fontWithPalettes(2)

        // Act
        let inflated = MushafTajweedFontData.inflate(MushafFixtures.deflated(font))

        // Assert
        XCTAssertEqual(inflated, font)
    }

    // MARK: Assets

    func test_assetNames_should_padPageAndJuz() {
        // Act & Assert
        XCTAssertEqual(MushafTajweedAssets.assetName(forPage: 7), "tajweed-page007")
    }

    func test_bundledPage1_should_loadInBothPalettes() throws {
        // Arrange
        let stored = try XCTUnwrap(NSDataAsset(name: MushafTajweedAssets.assetName(forPage: 1))?.data)
        let font = try XCTUnwrap(MushafTajweedFontData.inflate(stored))

        // Act
        let descriptors = MushafTajweedPalette.allCases.map {
            MushafTajweedFontData.font(font, using: $0).flatMap(MushafTajweedFontData.descriptor)
        }

        // Assert
        XCTAssertTrue(descriptors.allSatisfy { $0 != nil })
    }

    func test_everyPageFont_should_shipInTheApp() {
        // Act
        let missing = (1...604).filter {
            NSDataAsset(name: MushafTajweedAssets.assetName(forPage: $0)) == nil
        }

        // Assert
        XCTAssertTrue(missing.isEmpty, "\(missing)")
    }

    func test_palette_should_followTajweedAndAppearance() {
        // Act & Assert
        XCTAssertEqual(MushafTajweedPalette(tajweed: true, dark: false), .light)
        XCTAssertEqual(MushafTajweedPalette(tajweed: true, dark: true), .dark)
        XCTAssertEqual(MushafTajweedPalette(tajweed: false, dark: false), .plainLight)
        XCTAssertEqual(MushafTajweedPalette(tajweed: false, dark: true), .plainDark)
    }

    func test_bundledFont_should_haveEveryPalette() throws {
        // Arrange
        let stored = try XCTUnwrap(NSDataAsset(name: MushafTajweedAssets.assetName(forPage: 300))?.data)
        let font = try XCTUnwrap(MushafTajweedFontData.inflate(stored))

        // Act
        let fonts = MushafTajweedPalette.allCases.map { MushafTajweedFontData.font(font, using: $0) }

        // Assert
        XCTAssertTrue(fonts.allSatisfy { $0 != nil })
    }

    // MARK: Page fonts

    func test_pageFonts_should_readStoredFontAtSize() throws {
        // Arrange
        let stored = try XCTUnwrap(NSDataAsset(name: MushafTajweedAssets.assetName(forPage: 1))?.data)
        let fonts = MushafPageFonts(storedFont: { $0 == 2 ? stored : nil })

        // Act
        let font = fonts.font(page: 2, palette: .plainDark, size: 20)

        // Assert
        XCTAssertEqual(font.map(CTFontGetSize), 20)
        XCTAssertNil(fonts.font(page: 3, palette: .light, size: 20))
    }
}
