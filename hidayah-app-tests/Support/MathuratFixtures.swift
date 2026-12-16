//
//  MathuratFixtures.swift
//  hidayah-app-tests
//

import Foundation
@testable import hidayah_app

/// A loader serving in-memory entries, so tests don't depend on the bundled
/// text. Used only from the main actor.
final class FakeMathuratLoader: MathuratLoading, @unchecked Sendable {
    var entries: [MathuratEntry]
    var error: Error?
    /// Entries served for one edition instead of `entries`.
    var entriesByEdition: [MathuratEdition: [MathuratEntry]] = [:]
    private(set) var requests: [MathuratTime] = []
    private(set) var editionRequests: [MathuratEdition] = []
    private(set) var languageRequests: [MathuratLanguage] = []

    init(entries: [MathuratEntry] = MathuratFixtures.entries()) {
        self.entries = entries
    }

    func entries(
        for time: MathuratTime,
        edition: MathuratEdition,
        language: MathuratLanguage
    ) throws -> [MathuratEntry] {
        requests.append(time)
        editionRequests.append(edition)
        languageRequests.append(language)
        if let error {
            throw error
        }
        return (entriesByEdition[edition] ?? entries).filter { $0.reading.includes(time) }
    }
}

enum MathuratFixtures {
    static func entry(
        id: Int,
        order: Int? = nil,
        title: String? = nil,
        repeatCount: Int = 1,
        reading: MathuratEntry.Reading = .both
    ) -> MathuratEntry {
        MathuratEntry(
            id: id,
            order: order ?? id,
            title: title,
            repeatCount: repeatCount,
            reading: reading,
            arabic: "أَعُوذُ بِاللَّهِ \(id)",
            translation: "Aku berlindung \(id)"
        )
    }

    /// Two entries for both sessions, plus one morning-only and one
    /// evening-only du'a.
    static func entries() -> [MathuratEntry] {
        [
            entry(id: 1),
            entry(id: 2, title: "Al Fatihah (1-7)"),
            entry(id: 13, repeatCount: 3, reading: .morning),
            entry(id: 14, repeatCount: 3, reading: .evening)
        ]
    }

    /// 10:00 or 16:00 on a fixed day in the tracker calendar.
    static func clock(morning: Bool) -> TestClock {
        TestClock(TestClock.date(year: 2026, month: 11, day: 4, hour: morning ? 10 : 16))
    }
}
