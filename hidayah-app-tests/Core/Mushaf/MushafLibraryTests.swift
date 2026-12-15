//
//  MushafLibraryTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class MushafLibraryTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MushafLibraryTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        try super.tearDownWithError()
    }

    // MARK: Failures

    func test_layout_should_throwMissingResource_when_bundleIsMissing() {
        // Arrange
        let loader = BundleMushafLoader(directory: nil)

        // Act & Assert
        XCTAssertThrowsError(try loader.layout()) { error in
            XCTAssertEqual(error as? MushafLoadError, .missingResource)
        }
    }

    func test_layout_should_throwCorrupt_when_jsonIsInvalid() throws {
        // Arrange
        try Data("{ nope".utf8).write(to: directory.appendingPathComponent("pages.json"))
        let loader = BundleMushafLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.layout()) { error in
            XCTAssertEqual(error as? MushafLoadError, .corrupt)
        }
    }

    func test_tajweedLines_should_throwMissingResource_when_fileIsMissing() {
        // Arrange
        let loader = BundleMushafLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.tajweedLines()) { error in
            XCTAssertEqual(error as? MushafLoadError, .missingResource)
        }
    }

    func test_tajweedLines_should_throwCorrupt_when_jsonIsInvalid() throws {
        // Arrange
        try Data("{ nope".utf8).write(to: directory.appendingPathComponent(MushafTajweedLines.fileName))
        let loader = BundleMushafLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.tajweedLines()) { error in
            XCTAssertEqual(error as? MushafLoadError, .corrupt)
        }
    }

    // MARK: Bundled content

    func test_bundledLayout_should_coverEveryPageInOrder() throws {
        // Arrange
        let loader = BundleMushafLoader()

        // Act
        let layout = try loader.layout()

        // Assert
        XCTAssertEqual(layout.pageCount, 604)
        XCTAssertEqual(layout.juzStarts.count, 30)
        XCTAssertEqual(layout.surahStartPages, layout.surahStartPages.sorted())
        XCTAssertEqual(layout.pageStarts, layout.pageStarts.sorted())
    }

    func test_bundledLines_should_startEachPageWhereTheLayoutDoes() throws {
        // Arrange
        let loader = BundleMushafLoader()

        // Act
        let layout = try loader.layout()
        let lines = try loader.tajweedLines()

        // Assert
        XCTAssertEqual(lines.pageStarts, layout.pageStarts)
        for surah in 1...MushafLayout.surahCount {
            let page = layout.startPage(ofSurah: surah)
            let titles = lines.lines(onPage: page)?.contains(.surahTitle(surah)) ?? false
            let titleAtFootOfPreviousPage = lines.lines(onPage: page - 1)?.contains(.surahTitle(surah)) ?? false
            XCTAssertTrue(titles || titleAtFootOfPreviousPage, "surah \(surah)")
        }
    }

    func test_bundledLayout_should_followThe1421Print() throws {
        // Arrange
        let loader = BundleMushafLoader()

        // Act
        let layout = try loader.layout()

        // Assert: pages the older print breaks differently.
        XCTAssertEqual(layout.pageStarts[585], .init(surah: 80, ayah: 41))
        XCTAssertEqual(layout.juz(onPage: 582), 30)
    }
}
