//
//  MathuratLibrary.swift
//  hidayah-app
//

import Foundation
import OSLog

enum MathuratLoadError: Error, Equatable {
    case missingResource
    case corrupt
}

protocol MathuratLoading: Sendable {
    /// The entries of `edition` read at `time`, in reading order, with
    /// translations in `language` where the edition has it.
    func entries(
        for time: MathuratTime,
        edition: MathuratEdition,
        language: MathuratLanguage
    ) throws -> [MathuratEntry]
}

extension MathuratLoading {
    /// The Sughra entries read at `time`, in Malay.
    func entries(for time: MathuratTime) throws -> [MathuratEntry] {
        try entries(for: time, edition: .sughra, language: .malay)
    }
}

/// Reads the bundled Al-Mathurat editions from `Mathurat.bundle`:
/// `sughra.json` and `kubra.json`.
struct BundleMathuratLoader: MathuratLoading {
    private let directory: URL?

    private static let logger = Logger(
        subsystem: "com.hasifofficial.simple-quran",
        category: "Mathurat"
    )

    init(
        directory: URL? = Bundle.main.url(
            forResource: "Mathurat",
            withExtension: "bundle"
        )
    ) {
        self.directory = directory
    }

    func entries(
        for time: MathuratTime,
        edition: MathuratEdition,
        language: MathuratLanguage
    ) throws -> [MathuratEntry] {
        guard let url = directory?.appendingPathComponent(edition.fileName),
              let data = try? Data(contentsOf: url) else {
            Self.logger.error("Missing Al-Mathurat file \(edition.fileName, privacy: .public)")
            throw MathuratLoadError.missingResource
        }

        do {
            return try JSONDecoder()
                .decode(MathuratFileDTO.self, from: data)
                .entries(for: time, in: language)
        } catch {
            Self.logger.error(
                "Corrupt Al-Mathurat file: \(String(describing: error), privacy: .public)"
            )
            throw MathuratLoadError.corrupt
        }
    }
}
