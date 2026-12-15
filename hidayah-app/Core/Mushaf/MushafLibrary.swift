//
//  MushafLibrary.swift
//  hidayah-app
//

import Foundation
import OSLog

enum MushafLoadError: Error, Equatable {
    case missingResource
    case corrupt
}

protocol MushafLoading: Sendable {
    func layout() throws -> MushafLayout

    /// The words on every line of every page.
    func tajweedLines() throws -> MushafTajweedLines
}

/// Reads the bundled Mushaf layout and page lines from `Mushaf.bundle`.
struct BundleMushafLoader: MushafLoading {
    static let layoutFileName = "pages.json"

    private let directory: URL?

    private static let logger = Logger(
        subsystem: "com.hasifofficial.simple-quran",
        category: "Mushaf"
    )

    init(
        directory: URL? = Bundle.main.url(
            forResource: "Mushaf",
            withExtension: "bundle"
        )
    ) {
        self.directory = directory
    }

    func layout() throws -> MushafLayout {
        guard let url = directory?.appendingPathComponent(Self.layoutFileName),
              let data = try? Data(contentsOf: url) else {
            Self.logger.error("Missing Mushaf layout file")
            throw MushafLoadError.missingResource
        }

        do {
            return try JSONDecoder()
                .decode(MushafLayoutDTO.self, from: data)
                .layout()
        } catch {
            Self.logger.error(
                "Corrupt Mushaf layout file: \(String(describing: error), privacy: .public)"
            )
            throw MushafLoadError.corrupt
        }
    }

    /// Lines already read, by file: decoding them takes a moment, and the
    /// reader opens often. NSCache is thread-safe.
    nonisolated(unsafe) private static let linesCache = NSCache<NSURL, LinesBox>()

    private final class LinesBox {
        let lines: MushafTajweedLines
        init(_ lines: MushafTajweedLines) { self.lines = lines }
    }

    func tajweedLines() throws -> MushafTajweedLines {
        let url = directory?.appendingPathComponent(MushafTajweedLines.fileName)
        if let url, let cached = Self.linesCache.object(forKey: url as NSURL) {
            return cached.lines
        }
        guard let url, let data = try? Data(contentsOf: url) else {
            Self.logger.error("Missing Mushaf lines")
            throw MushafLoadError.missingResource
        }

        do {
            let lines = try JSONDecoder()
                .decode(MushafTajweedLinesDTO.self, from: data)
                .lines()
            Self.linesCache.setObject(LinesBox(lines), forKey: url as NSURL)
            return lines
        } catch {
            Self.logger.error(
                "Corrupt Mushaf lines: \(String(describing: error), privacy: .public)"
            )
            throw MushafLoadError.corrupt
        }
    }
}
