//
//  MushafTajweedLinesTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class MushafTajweedLinesTests: XCTestCase {
    private func decode(_ json: String) throws -> MushafTajweedLines {
        try JSONDecoder()
            .decode(MushafTajweedLinesDTO.self, from: Data(json.utf8))
            .lines()
    }

    // MARK: Decoding

    func test_decode_should_readTitlesBismillahAndWords() throws {
        // Arrange
        let json = """
        {"pageCount":1,"pages":[[{"t":"s","s":2},{"t":"b"},{"t":"a","w":[["x",2,1],["y",2,1]]}]]}
        """

        // Act
        let lines = try decode(json)

        // Assert
        XCTAssertEqual(lines.lines(onPage: 1), [
            .surahTitle(2),
            .bismillah,
            .words([MushafFixtures.word("x", 2, 1), MushafFixtures.word("y", 2, 1)])
        ])
    }

    func test_decode_should_throw_when_lineTypeIsUnknown() {
        // Arrange
        let json = #"{"pageCount":1,"pages":[[{"t":"q"}]]}"#

        // Act & Assert
        XCTAssertThrowsError(try decode(json))
    }

    func test_decode_should_throw_when_pageCountDisagrees() {
        // Arrange
        let json = #"{"pageCount":2,"pages":[[{"t":"b"}]]}"#

        // Act & Assert
        XCTAssertThrowsError(try decode(json))
    }

    func test_decode_should_throw_when_surahIsOutOfRange() {
        // Arrange
        let json = #"{"pageCount":1,"pages":[[{"t":"s","s":115}]]}"#

        // Act & Assert
        XCTAssertThrowsError(try decode(json))
    }

    func test_lines_should_returnNil_when_pageIsOutOfRange() {
        // Arrange
        let lines = MushafFixtures.tajweedLines()

        // Act & Assert
        XCTAssertNil(lines.lines(onPage: 0))
        XCTAssertNil(lines.lines(onPage: 5))
    }

    // MARK: Derived

    func test_bismillahWords_should_beFatihaFirstAyahWithoutItsMarker() {
        // Arrange
        let lines = MushafFixtures.tajweedLines()

        // Act
        let words = lines.bismillahWords

        // Assert
        XCTAssertEqual(words.map(\.glyphs), ["a", "b"])
    }

    func test_endsSurah_should_lookAtTheNextLineAcrossPages() {
        // Arrange
        let lines = MushafFixtures.tajweedLines()

        // Act & Assert
        XCTAssertTrue(lines.endsSurah(page: 1, line: 2), "next page opens with a title")
        XCTAssertFalse(lines.endsSurah(page: 1, line: 1))
        XCTAssertTrue(lines.endsSurah(page: 3, line: 0), "next page opens with a title")
        XCTAssertFalse(lines.endsSurah(page: 2, line: 2))
        XCTAssertTrue(lines.endsSurah(page: 4, line: 2), "end of the Mushaf")
    }

    // MARK: Bundled lines

    func test_bundledLines_should_holdEveryPageAndSurah() throws {
        // Arrange
        let loader = BundleMushafLoader()

        // Act
        let lines = try loader.tajweedLines()

        // Assert
        XCTAssertEqual(lines.pageCount, 604)
        XCTAssertEqual(lines.lines(onPage: 1)?.count, 8)
        XCTAssertEqual(lines.lines(onPage: 2)?.count, 8)
        for page in 3...604 {
            XCTAssertEqual(lines.lines(onPage: page)?.count, 15, "page \(page)")
        }

        let all = lines.pages.flatMap { $0 }
        let titles = all.compactMap { line -> Int? in
            if case .surahTitle(let surah) = line { return surah }
            return nil
        }
        let bismillahs = all.filter { $0 == .bismillah }
        XCTAssertEqual(titles, Array(1...114))
        XCTAssertEqual(bismillahs.count, 112, "all but Al-Fatiha and At-Tawbah")
        XCTAssertEqual(lines.bismillahWords.count, 4)
    }
}
