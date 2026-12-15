//
//  MushafFixtures.swift
//  hidayah-app-tests
//

import Foundation
@testable import hidayah_app

/// A loader serving a small made-up layout and its lines.
final class FakeMushafLoader: MushafLoading, @unchecked Sendable {
    var layoutResult: Result<MushafLayout, MushafLoadError>
    var linesResult: Result<MushafTajweedLines, MushafLoadError>

    init(
        layout: MushafLayout = MushafFixtures.layout(),
        lines: MushafTajweedLines = MushafFixtures.tajweedLines()
    ) {
        layoutResult = .success(layout)
        linesResult = .success(lines)
    }

    func layout() throws -> MushafLayout {
        try layoutResult.get()
    }

    func tajweedLines() throws -> MushafTajweedLines {
        try linesResult.get()
    }
}

enum MushafFixtures {
    /// Four pages: 1:1, 2:1, 2:6 and 3:1, with juz 2 starting at 2:6. Every
    /// other surah starts on page 4. Quarters start at 1:1, 2:3, 2:4, 2:5
    /// and 2:6, so hizb 2 begins on page 3.
    static func layout(withQuarters: Bool = true) -> MushafLayout {
        MushafLayout(
            pageCount: 4,
            surahStartPages: [1, 2, 4] + Array(repeating: 4, count: 111),
            pageStarts: [
                .init(surah: 1, ayah: 1),
                .init(surah: 2, ayah: 1),
                .init(surah: 2, ayah: 6),
                .init(surah: 3, ayah: 1)
            ],
            juzStarts: [
                .init(surah: 1, ayah: 1),
                .init(surah: 2, ayah: 6)
            ],
            hizbQuarterStarts: withQuarters
                ? [
                    .init(surah: 1, ayah: 1),
                    .init(surah: 2, ayah: 3),
                    .init(surah: 2, ayah: 4),
                    .init(surah: 2, ayah: 5),
                    .init(surah: 2, ayah: 6)
                ]
                : []
        )
    }
}

// MARK: - Tajweed

extension MushafFixtures {
    static func word(_ glyphs: String, _ surah: Int, _ ayah: Int) -> MushafTajweedLine.Word {
        MushafTajweedLine.Word(glyphs: glyphs, surah: surah, ayah: ayah)
    }

    /// The lines of the four pages of `layout()`.
    static func tajweedLines() -> MushafTajweedLines {
        MushafTajweedLines(pages: [
            [
                .surahTitle(1),
                .words([word("a", 1, 1), word("b", 1, 1), word("1", 1, 1)]),
                .words([word("c", 1, 2), word("2", 1, 2)])
            ],
            [
                .surahTitle(2),
                .bismillah,
                .words([word("d", 2, 1), word("e", 2, 4)])
            ],
            [
                .words([word("f", 2, 6), word("g", 2, 9)])
            ],
            [
                .surahTitle(3),
                .bismillah,
                .words([word("h", 3, 1)])
            ]
        ])
    }

    /// A deflated font, as the asset catalogue stores them.
    static func deflated(_ data: Data) -> Data {
        (try? (data as NSData).compressed(using: .zlib) as Data) ?? Data()
    }

    /// A minimal font file: an sfnt header, a table directory with one
    /// CPAL table, and that table with `palettes` palettes whose first
    /// colour indices are 0, 10, 20 and so on.
    static func fontWithPalettes(_ palettes: Int) -> Data {
        var bytes: [UInt8] = []
        func u16(_ value: Int) { bytes += [UInt8(value >> 8 & 0xFF), UInt8(value & 0xFF)] }
        func u32(_ value: Int) { u16(value >> 16); u16(value & 0xFFFF) }

        // Header: version, one table, search fields.
        u32(0x0001_0000); u16(1); u16(16); u16(0); u16(0)
        // Directory: CPAL at offset 28.
        bytes += Array("CPAL".utf8); u32(0); u32(28); u32(12 + 2 * palettes)
        // CPAL: version, entries, palettes, colours, colour offset, indices.
        u16(0); u16(10); u16(palettes); u16(10 * palettes); u32(0)
        for palette in 0..<palettes { u16(palette * 10) }
        return Data(bytes)
    }
}
