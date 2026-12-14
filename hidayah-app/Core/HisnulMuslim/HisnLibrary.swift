//
//  HisnLibrary.swift
//  hidayah-app
//

import Foundation
import OSLog

enum HisnLoadError: Error, Equatable {
    case missingResource
    case corrupt
}

protocol HisnLoading: Sendable {
    /// Every chapter in book order, translated into `language`.
    func chapters(in language: HisnLanguage) throws -> [HisnChapter]
}

/// Reads the bundled Hisnul Muslim from `HisnulMuslim.bundle/hisn.json`.
struct BundleHisnLoader: HisnLoading {
    static let fileName = "hisn.json"

    private let directory: URL?

    private static let logger = Logger(
        subsystem: "com.hasifofficial.simple-quran",
        category: "HisnulMuslim"
    )

    init(
        directory: URL? = Bundle.main.url(
            forResource: "HisnulMuslim",
            withExtension: "bundle"
        )
    ) {
        self.directory = directory
    }

    func chapters(in language: HisnLanguage) throws -> [HisnChapter] {
        guard let url = directory?.appendingPathComponent(Self.fileName),
              let data = try? Data(contentsOf: url) else {
            Self.logger.error("Missing Hisnul Muslim file")
            throw HisnLoadError.missingResource
        }

        do {
            return try JSONDecoder()
                .decode(HisnFileDTO.self, from: data)
                .chapters(in: language)
        } catch {
            Self.logger.error(
                "Corrupt Hisnul Muslim file: \(String(describing: error), privacy: .public)"
            )
            throw HisnLoadError.corrupt
        }
    }
}
