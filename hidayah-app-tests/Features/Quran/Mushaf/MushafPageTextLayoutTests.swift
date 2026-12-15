//
//  MushafPageTextLayoutTests.swift
//  hidayah-app-tests
//

import CoreText
import UIKit
import XCTest
@testable import hidayah_app

final class MushafPageTextLayoutTests: XCTestCase {
    typealias Ayah = MushafLayout.AyahReference

    /// 15 rows of 30 points on a page 300 wide.
    private let size = CGSize(width: 300, height: 450)

    private func makeLayout(_ lines: [MushafTajweedLine]) -> MushafPageTextLayout {
        MushafPageTextLayout(
            lines: lines + Array(repeating: .words([]), count: 15 - lines.count),
            endsSurah: Array(repeating: false, count: 15),
            centresLines: false,
            bismillah: [MushafFixtures.word("b", 1, 1)],
            size: size,
            color: UIColor.black.cgColor,
            font: { CTFontCreateWithName("Helvetica" as CFString, $0, nil) },
            bismillahFont: { CTFontCreateWithName("Helvetica" as CFString, $0, nil) }
        )
    }

    /// Ayah 2:1 runs over the first two rows and 2:2 ends the second.
    private var twoAyahs: [MushafTajweedLine] {
        [
            .words([MushafFixtures.word("aa", 2, 1), MushafFixtures.word("bb", 2, 1)]),
            .words([MushafFixtures.word("cc", 2, 1), MushafFixtures.word("dd", 2, 2)])
        ]
    }

    func test_ayahAt_should_findTheWordUnderThePoint() {
        // Arrange
        let layout = makeLayout(twoAyahs)
        let lastWord = layout.words[3].frame

        // Act
        let ayah = layout.ayah(at: CGPoint(x: lastWord.midX, y: lastWord.midY))

        // Assert
        XCTAssertEqual(ayah, Ayah(surah: 2, ayah: 2))
    }

    func test_ayahAt_should_beNil_onATitle() {
        // Arrange
        let layout = makeLayout([.surahTitle(2)] + twoAyahs)

        // Act
        let ayah = layout.ayah(at: CGPoint(x: 150, y: 15))

        // Assert
        XCTAssertNil(ayah)
        XCTAssertEqual(layout.titles.first?.surah, 2)
    }

    func test_ayahAt_should_skipTheBismillah() {
        // Arrange
        let layout = makeLayout([.bismillah] + twoAyahs)

        // Act
        let ayah = layout.ayah(at: CGPoint(x: 150, y: 15))

        // Assert
        XCTAssertNil(ayah)
    }

    func test_highlightFrames_should_coverEachRowTheAyahRunsOver() {
        // Arrange
        let layout = makeLayout(twoAyahs)

        // Act
        let frames = layout.highlightFrames(for: Ayah(surah: 2, ayah: 1))

        // Assert
        XCTAssertEqual(frames.count, 2)
        XCTAssertLessThan(frames[0].midY, frames[1].midY)
        XCTAssertTrue(frames[0].contains(CGPoint(x: layout.words[0].frame.midX, y: 15)))
        XCTAssertTrue(frames[0].contains(CGPoint(x: layout.words[1].frame.midX, y: 15)))
    }

    func test_endMarkerFrame_should_beTheAyahsLastWord() {
        // Arrange
        let layout = makeLayout(twoAyahs)

        // Act
        let marker = layout.endMarkerFrame(for: Ayah(surah: 2, ayah: 1))

        // Assert
        XCTAssertEqual(marker, layout.words[2].frame)
    }

    func test_ayahs_should_listEachAyahOnceInOrder() {
        // Arrange
        let layout = makeLayout(twoAyahs)

        // Act & Assert
        XCTAssertEqual(layout.ayahs, [Ayah(surah: 2, ayah: 1), Ayah(surah: 2, ayah: 2)])
    }
}
