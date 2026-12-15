//
//  MushafTajweedFonts.swift
//  hidayah-app
//

import CoreText
import Foundation
import UIKit

/// The colour palettes in every Mushaf page font. Core Text has no way to
/// pick one, and always draws a colour font with its first palette.
enum MushafTajweedPalette: Int, CaseIterable, Sendable {
    /// Tajweed colours on black text.
    case light = 0
    /// Tajweed colours on white text.
    case dark = 1
    /// Black text; only the ayah markers keep their colours.
    case plainLight = 3
    /// White text; only the ayah markers keep their colours.
    case plainDark = 4

    init(tajweed: Bool, dark: Bool) {
        switch (tajweed, dark) {
        case (true, false): self = .light
        case (true, true): self = .dark
        case (false, false): self = .plainLight
        case (false, true): self = .plainDark
        }
    }
}

/// Reading the Mushaf page fonts, which are stored deflated.
enum MushafTajweedFontData {
    /// Inflates a page font stored as raw deflate.
    static func inflate(_ data: Data) -> Data? {
        try? (data as NSData).decompressed(using: .zlib) as Data
    }

    /// The font with `palette` moved to the front of its colour palette
    /// table, so Core Text draws with it. Nil when the font has no such
    /// palette.
    static func font(_ font: Data, using palette: MushafTajweedPalette) -> Data? {
        guard let cpal = tableOffset(of: "CPAL", in: font),
              let paletteCount = uint16(in: font, at: cpal + 4),
              palette.rawValue < paletteCount else {
            return nil
        }
        guard palette.rawValue > 0 else { return font }

        // The CPAL header is version, entries per palette, palette count,
        // colour count and the colour array's offset (12 bytes), then each
        // palette's first colour index. Swapping two of those indices
        // reorders the palettes.
        let first = cpal + 12
        let chosen = first + 2 * palette.rawValue
        guard chosen + 2 <= font.count else { return nil }

        var bytes = [UInt8](font)
        bytes.swapAt(first, chosen)
        bytes.swapAt(first + 1, chosen + 1)
        return Data(bytes)
    }

    static func descriptor(for font: Data) -> CTFontDescriptor? {
        CTFontManagerCreateFontDescriptorFromData(font as CFData)
    }

    /// Where a table starts, from the font's table directory.
    private static func tableOffset(of tag: String, in font: Data) -> Int? {
        guard let tableCount = uint16(in: font, at: 4) else { return nil }
        let tagBytes = Array(tag.utf8)

        for index in 0..<tableCount {
            let record = 12 + 16 * index
            guard record + 16 <= font.count else { return nil }
            let start = font.startIndex + record
            if Array(font[start..<start + 4]) == tagBytes {
                return uint32(in: font, at: record + 8)
            }
        }
        return nil
    }

    private static func uint16(in data: Data, at offset: Int) -> Int? {
        guard offset >= 0, offset + 2 <= data.count else { return nil }
        let start = data.startIndex + offset
        return Int(data[start]) << 8 | Int(data[start + 1])
    }

    private static func uint32(in data: Data, at offset: Int) -> Int? {
        guard let high = uint16(in: data, at: offset),
              let low = uint16(in: data, at: offset + 2) else { return nil }
        return high << 16 | low
    }
}

// MARK: - Fonts

/// Names of the page font assets.
enum MushafTajweedAssets {
    static func assetName(forPage page: Int) -> String {
        String(format: "tajweed-page%03d", page)
    }
}

/// The Mushaf's page fonts, each page set in its own font, read from the
/// app's asset catalogue.
final class MushafPageFonts: @unchecked Sendable {
    static let shared = MushafPageFonts()

    /// The page's font as stored, deflated.
    private let storedFont: @Sendable (Int) -> Data?

    /// Font descriptors by page and palette. Each holds its inflated font,
    /// a few hundred kilobytes; enough for a spread, its neighbours and a
    /// row of navigator thumbnails. NSCache is thread-safe.
    private let descriptors: NSCache<NSString, CTFontDescriptor> = {
        let cache = NSCache<NSString, CTFontDescriptor>()
        cache.countLimit = 48
        return cache
    }()

    init(
        storedFont: @escaping @Sendable (Int) -> Data? = { page in
            NSDataAsset(name: MushafTajweedAssets.assetName(forPage: page))?.data
        }
    ) {
        self.storedFont = storedFont
    }

    /// The page's font at `size`, or nil when it is missing or can't be
    /// read.
    func font(page: Int, palette: MushafTajweedPalette, size: CGFloat) -> CTFont? {
        let key = "\(page)-\(palette.rawValue)" as NSString
        if let descriptor = descriptors.object(forKey: key) {
            return CTFontCreateWithFontDescriptor(descriptor, size, nil)
        }

        guard let stored = storedFont(page),
              let inflated = MushafTajweedFontData.inflate(stored),
              let font = MushafTajweedFontData.font(inflated, using: palette),
              let descriptor = MushafTajweedFontData.descriptor(for: font) else {
            return nil
        }
        descriptors.setObject(descriptor, forKey: key)
        return CTFontCreateWithFontDescriptor(descriptor, size, nil)
    }
}
