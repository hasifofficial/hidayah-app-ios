//
//  MushafTajweedLines.swift
//  hidayah-app
//

import Foundation

/// One line of a Mushaf page. Each page has its own colour font in
/// which every word on the page is a single glyph, so a line of words is
/// those glyphs set right to left.
enum MushafTajweedLine: Equatable, Sendable {
    struct Word: Equatable, Sendable {
        /// The word's glyph in its page's font. An ayah's last "word" is its
        /// number in an end-of-ayah marker.
        let glyphs: String
        let surah: Int
        let ayah: Int
    }

    /// The ornamented title above a surah's first ayah.
    case surahTitle(Int)
    /// The bismillah between a surah's title and its first ayah, drawn from
    /// Al-Fatiha's first ayah on page 1.
    case bismillah
    case words([Word])
}

/// The lines of all 604 pages, from `Mushaf.bundle/tajweed-lines.json`.
/// Pages 1 and 2 have 8 lines; every other page has 15.
struct MushafTajweedLines: Equatable, Sendable {
    static let fileName = "tajweed-lines.json"
    static let linesPerPage = 15

    let pages: [[MushafTajweedLine]]

    var pageCount: Int {
        pages.count
    }

    /// The page's lines, top to bottom, or nil outside 1…pageCount.
    func lines(onPage page: Int) -> [MushafTajweedLine]? {
        guard pages.indices.contains(page - 1) else { return nil }
        return pages[page - 1]
    }

    /// Whether the line is a surah's last, so it is centred rather than
    /// stretched when it is short: the next line, here or on the next page,
    /// is a surah title, or there is none.
    func endsSurah(page: Int, line: Int) -> Bool {
        guard let lines = lines(onPage: page) else { return false }
        let next = line + 1 < lines.count
            ? lines[line + 1]
            : self.lines(onPage: page + 1)?.first
        guard let next else { return true }
        if case .surahTitle = next { return true }
        return false
    }

    /// The first ayah on each page, which `pages.json` lists too.
    var pageStarts: [MushafLayout.AyahReference] {
        pages.map { lines in
            for case .words(let words) in lines {
                if let first = words.first {
                    return MushafLayout.AyahReference(surah: first.surah, ayah: first.ayah)
                }
            }
            return MushafLayout.AyahReference(surah: 1, ayah: 1)
        }
    }

    /// Al-Fatiha's first ayah without its end marker: the bismillah every
    /// surah but At-Tawbah opens with, in page 1's font.
    var bismillahWords: [MushafTajweedLine.Word] {
        guard let lines = lines(onPage: 1) else { return [] }
        let words = lines.flatMap { line -> [MushafTajweedLine.Word] in
            if case .words(let words) = line { return words }
            return []
        }
        let firstAyah = words.filter { $0.surah == 1 && $0.ayah == 1 }
        return Array(firstAyah.dropLast())
    }
}

// MARK: - Decoding

/// A line is `{"t":"s","s":2}` for a surah title, `{"t":"b"}` for a
/// bismillah, or `{"t":"a","w":[["glyph",2,6], …]}` for words, each word
/// as its glyph, surah and ayah.
struct MushafTajweedLinesDTO: Decodable {
    struct Line: Decodable {
        let t: String
        var s: Int? = nil
        var w: [Word]? = nil
    }

    struct Word: Decodable {
        let glyphs: String
        let surah: Int
        let ayah: Int

        init(from decoder: Decoder) throws {
            var container = try decoder.unkeyedContainer()
            glyphs = try container.decode(String.self)
            surah = try container.decode(Int.self)
            ayah = try container.decode(Int.self)
        }
    }

    enum DecodingError: Error {
        case invalid
    }

    let pageCount: Int
    let pages: [[Line]]

    func lines() throws -> MushafTajweedLines {
        guard pageCount > 0, pages.count == pageCount else {
            throw DecodingError.invalid
        }

        let pages = try pages.map { page in
            guard !page.isEmpty, page.count <= MushafTajweedLines.linesPerPage else {
                throw DecodingError.invalid
            }
            return try page.map(Self.line)
        }
        return MushafTajweedLines(pages: pages)
    }

    private static func line(_ line: Line) throws -> MushafTajweedLine {
        switch line.t {
        case "s":
            guard let surah = line.s, (1...114).contains(surah) else {
                throw DecodingError.invalid
            }
            return .surahTitle(surah)
        case "b":
            return .bismillah
        case "a":
            guard let words = line.w, !words.isEmpty else {
                throw DecodingError.invalid
            }
            return .words(words.map {
                MushafTajweedLine.Word(glyphs: $0.glyphs, surah: $0.surah, ayah: $0.ayah)
            })
        default:
            throw DecodingError.invalid
        }
    }
}
