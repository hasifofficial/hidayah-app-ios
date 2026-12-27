//
//  MathuratLibraryTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class MathuratLibraryTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MathuratLibraryTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        try super.tearDownWithError()
    }

    // MARK: Failures

    func test_entries_should_throwMissingResource_when_bundleIsMissing() {
        // Arrange
        let loader = BundleMathuratLoader(directory: nil)

        // Act & Assert
        XCTAssertThrowsError(try loader.entries(for: .morning)) { error in
            XCTAssertEqual(error as? MathuratLoadError, .missingResource)
        }
    }

    func test_entries_should_throwMissingResource_when_fileIsMissing() {
        // Arrange
        let loader = BundleMathuratLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.entries(for: .morning)) { error in
            XCTAssertEqual(error as? MathuratLoadError, .missingResource)
        }
    }

    func test_entries_should_throwCorrupt_when_jsonIsInvalid() throws {
        // Arrange
        try Data("{ not json".utf8).write(to: directory.appendingPathComponent("sughra.json"))
        let loader = BundleMathuratLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.entries(for: .morning)) { error in
            XCTAssertEqual(error as? MathuratLoadError, .corrupt)
        }
    }

    func test_entries_should_decodeFileFromDirectory() throws {
        // Arrange
        let json = #"{"entries":[{"id":1,"order":1,"title":"","repeat":3,"time":"both","arabic":"ا","translation":"t"}]}"#
        try Data(json.utf8).write(to: directory.appendingPathComponent("sughra.json"))
        let loader = BundleMathuratLoader(directory: directory)

        // Act
        let entries = try loader.entries(for: .evening)

        // Assert
        XCTAssertEqual(entries.map(\.id), [1])
        XCTAssertEqual(entries.first?.repeatCount, 3)
    }

    // MARK: Bundled content
    //
    // These guard against accidental edits to the religious text. They do
    // not prove it is correct; that needs a review against a printed
    // Al-Ma'thurat.

    func test_bundledSughra_should_haveExpectedEntriesPerSession() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let morning = try loader.entries(for: .morning)
        let evening = try loader.entries(for: .evening)

        // Assert
        XCTAssertEqual(morning.count, 34)
        XCTAssertEqual(evening.count, 35)
        XCTAssertEqual(Set(morning.map(\.id)).union(evening.map(\.id)).count, 39)
    }

    func test_bundledSughra_should_startWithTaawudzAndAlFatihah() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let morning = try loader.entries(for: .morning)

        // Assert
        XCTAssertEqual(morning[0].arabic, "اَعُوذُ بِٱللهِ السَّمِيْعِ الْعَلِيْمِ مِنَ الشَّيْطَانِ الرَّجِيْمِ")
        XCTAssertEqual(morning[0].title, "Isti'azah (Memohon Perlindungan)")
        XCTAssertEqual(morning[1].title, "Al-Faatiha (1-7)")
    }

    func test_bundledSughra_should_useMorningAndEveningWordingInEachSession() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let morningOnly = try loader.entries(for: .morning).filter { $0.reading == .morning }
        let eveningOnly = try loader.entries(for: .evening).filter { $0.reading == .evening }

        // Assert
        XCTAssertEqual(morningOnly.count, 4)
        XCTAssertEqual(eveningOnly.count, 5)
        XCTAssertTrue(morningOnly.allSatisfy { $0.translation.contains("pagi") })
        XCTAssertTrue(eveningOnly.allSatisfy {
            !$0.translation.contains("pagi")
                && ($0.translation.contains("petang") || $0.translation.contains("malam"))
        })
    }

    func test_bundledSughra_should_titleEveryEntry() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let untitled = try MathuratTime.allCases
            .flatMap { try loader.entries(for: $0) }
            .filter { $0.title == nil }

        // Assert
        XCTAssertTrue(untitled.isEmpty, "\(untitled.map(\.id))")
    }

    func test_bundledSughra_should_onlyUseKnownRepeatCounts() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let repeats = try Set(MathuratTime.allCases.flatMap {
            try loader.entries(for: $0).map(\.repeatCount)
        })

        // Assert
        XCTAssertEqual(repeats, [1, 3])
    }

    func test_bundledSughra_should_haveArabicAndTranslationForEveryEntry() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let entries = try MathuratTime.allCases.flatMap { try loader.entries(for: $0) }
        let incomplete = entries.filter {
            $0.arabic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || $0.translation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        // Assert
        XCTAssertTrue(incomplete.isEmpty, "\(incomplete.map(\.id))")
    }

    func test_bundledKubra_should_haveExpectedEntriesPerSession() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let morning = try loader.entries(for: .morning, edition: .kubra, language: .malay)
        let evening = try loader.entries(for: .evening, edition: .kubra, language: .malay)

        // Assert
        XCTAssertEqual(morning.count, 44)
        XCTAssertEqual(evening.count, 45)
        XCTAssertEqual(morning.first?.arabic, "اَعُوذُ بِٱللهِ السَّمِيْعِ الْعَلِيْمِ مِنَ الشَّيْطَانِ الرَّجِيْمِ")
        XCTAssertEqual(morning.map(\.order), morning.map(\.order).sorted())
        XCTAssertEqual(Set(morning.map(\.order)).count, morning.count)
        XCTAssertEqual(Set(evening.map(\.order)).count, evening.count)
    }

    func test_bundledEditions_should_haveTitleAndTranslationInEveryLanguage() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let languages: [MathuratLanguage] = [.malay, .english, .indonesian]
        let byLanguage = try languages.map { language in
            try MathuratEdition.allCases.flatMap { edition in
                try MathuratTime.allCases.flatMap {
                    try loader.entries(for: $0, edition: edition, language: language)
                }
            }
        }
        let incomplete = byLanguage.flatMap { $0 }.filter {
            $0.title == nil
                || $0.arabic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || $0.translation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        let malay = byLanguage[0].map(\.translation)
        let english = byLanguage[1].map(\.translation)
        let indonesian = byLanguage[2].map(\.translation)
        let untranslated = zip(malay, zip(english, indonesian)).filter {
            $0 == $1.0 || $0 == $1.1 || $1.0 == $1.1
        }

        // Assert
        XCTAssertTrue(incomplete.isEmpty, "\(incomplete.map(\.id))")
        XCTAssertTrue(untranslated.isEmpty, "\(untranslated.map(\.0))")
    }

    func test_bundledKubra_should_onlyUseKnownRepeatCounts() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        // Act
        let repeats = try Set(MathuratTime.allCases.flatMap {
            try loader.entries(for: $0, edition: .kubra, language: .malay).map(\.repeatCount)
        })

        // Assert
        XCTAssertEqual(repeats, [1, 3, 100])
    }

    func test_bundledKubra_should_haveExactRepeatCountForEveryEntry() throws {
        // Arrange
        let loader = BundleMathuratLoader()
        // Everything not listed here is read once.
        let threeTimes = Set(18...35).union([39, 40])
        let hundredTimes = 37

        for time in MathuratTime.allCases {
            // Act
            let entries = try loader.entries(for: time, edition: .kubra, language: .malay)

            // Assert
            for entry in entries {
                let expected = entry.order == hundredTimes
                    ? 100
                    : (threeTimes.contains(entry.order) ? 3 : 1)
                XCTAssertEqual(
                    entry.repeatCount,
                    expected,
                    "\(time) order \(entry.order): \(entry.title ?? "")"
                )
            }
        }
    }

    func test_bundledEditions_should_repeatSharedReadingsEqually() throws {
        // Arrange
        let loader = BundleMathuratLoader()

        for time in MathuratTime.allCases {
            // Act
            let sughra = try loader.entries(for: time, edition: .sughra, language: .malay)
            let kubra = try loader.entries(for: time, edition: .kubra, language: .malay)
            let shared = kubra.compactMap { entry in
                sughra.first { $0.arabic == entry.arabic }.map { (sughra: $0, kubra: entry) }
            }

            // Assert
            XCTAssertFalse(shared.isEmpty)
            for pair in shared {
                XCTAssertEqual(
                    pair.kubra.repeatCount,
                    pair.sughra.repeatCount,
                    "\(time): \(pair.kubra.title ?? "")"
                )
            }
        }
    }
}
