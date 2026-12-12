//
//  HidayahStoreMigrationTests.swift
//  hidayah-app-tests
//

import SwiftData
import XCTest
@testable import hidayah_app

@MainActor
final class HidayahStoreMigrationTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("HidayahStoreMigrationTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        directory = nil
        resetStorage()
        try await super.tearDown()
    }

    func test_makeContainer_should_keepV1DataWhenOpeningAV1Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        let taskID = UUID()
        try writeV1Store(at: url, taskID: taskID)

        // Act
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertTrue(store.isPersistent, String(describing: store.loadError))
        let tasks = store.loadTrackerData().tasks
        XCTAssertEqual(tasks.map(\.id), [taskID])
        XCTAssertEqual(tasks.map(\.name), ["Fajr prayer"])
        XCTAssertEqual(tasks.map(\.isCompleted), [true])
        XCTAssertEqual(store.loadHistorySummaries().map(\.dayKey), ["2026-11-01"])
        XCTAssertEqual(store.loadHistorySummaries().map(\.points), [40])
        XCTAssertEqual(store.bookmarks().map(\.surahNumber), [18])
    }

    func test_makeContainer_should_storeQadaRowsAfterMigratingAV1Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        try writeV1Store(at: url, taskID: UUID())
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Act
        store.saveQadaYear(hijriYear: 1446, owedDays: 5)
        store.insertQadaFast(QadaFast(date: Date(timeIntervalSince1970: 0), hijriYear: 1446))
        let reopened = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        let ledger = reopened.loadQadaLedger()
        XCTAssertEqual(ledger.years.map(\.owedDays), [5])
        XCTAssertEqual(ledger.years.map(\.madeUpDays), [1])
    }

    func test_makeContainer_should_keepV2DataWhenOpeningAV2Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        let taskID = UUID()
        try writeV2Store(at: url, taskID: taskID)

        // Act
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertTrue(store.isPersistent, String(describing: store.loadError))
        XCTAssertEqual(store.loadTrackerData().tasks.map(\.id), [taskID])
        XCTAssertEqual(store.bookmarks().map(\.surahNumber), [36])
        let ledger = store.loadQadaLedger()
        XCTAssertEqual(ledger.years.map(\.hijriYear), [1446])
        XCTAssertEqual(ledger.years.map(\.owedDays), [7])
        XCTAssertEqual(ledger.years.map(\.madeUpDays), [1])
    }

    func test_makeContainer_should_storeHaidPeriodsAfterMigratingAV2Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        try writeV2Store(at: url, taskID: UUID())
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })
        let period = HaidPeriod(
            kind: .nifas,
            startDate: Date(timeIntervalSince1970: 0),
            qadaResolvedYears: [1446]
        )

        // Act
        store.saveHaidPeriod(period)
        let reopened = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertEqual(reopened.loadHaidPeriods(), [period])
    }

    func test_makeContainer_should_keepV3DataWhenOpeningAV3Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        let periodID = UUID()
        try writeV3Store(at: url, periodID: periodID)

        // Act
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertTrue(store.isPersistent, String(describing: store.loadError))
        XCTAssertEqual(store.bookmarks().map(\.surahNumber), [67])
        XCTAssertEqual(store.loadHaidPeriods().map(\.id), [periodID])
        XCTAssertTrue(store.quranNotes().isEmpty)
    }

    func test_makeContainer_should_storeQuranNotesAfterMigratingAV3Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        try writeV3Store(at: url, periodID: UUID())
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Act
        store.saveQuranNote(surahNumber: 67, numberInSurah: 1, text: "Protection in the grave")
        let reopened = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertEqual(reopened.quranNotes().map(\.text), ["Protection in the grave"])
    }

    func test_makeContainer_should_keepV4DataWhenOpeningAV4Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        try writeV4Store(at: url)

        // Act
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertTrue(store.isPersistent, String(describing: store.loadError))
        XCTAssertEqual(store.bookmarks().map(\.surahNumber), [67])
        XCTAssertEqual(store.quranNotes().map(\.text), ["Protection in the grave"])
        XCTAssertTrue(store.hisnBookmarks().isEmpty)
    }

    func test_makeContainer_should_storeHisnBookmarksAfterMigratingAV4Store() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        try writeV4Store(at: url)
        let store = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Act
        store.toggleHisnBookmark(HisnBookmark(duaID: 20, chapterID: 12))
        let reopened = HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })

        // Assert
        XCTAssertEqual(reopened.hisnBookmarks(), [HisnBookmark(duaID: 20, chapterID: 12)])
    }

    // MARK: - Helpers

    /// Writes a store with the V4 schema only, as a copy of the app from
    /// before Hisnul Muslim bookmarks would have.
    private func writeV4Store(at url: URL) throws {
        let schema = Schema(versionedSchema: HidayahSchemaV4.self)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = ModelContext(container)

        context.insert(HidayahSchemaV4.StoredBookmark(surahNumber: 67, numberInSurah: 1))
        context.insert(
            HidayahSchemaV4.StoredQuranNote(
                id: UUID(),
                surahNumber: 67,
                numberInSurah: 1,
                text: "Protection in the grave",
                createdAt: Date(timeIntervalSince1970: 0),
                updatedAt: Date(timeIntervalSince1970: 0)
            )
        )
        try context.save()
    }

    /// Writes a store with the V3 schema only, as a copy of the app from
    /// before Quran notes would have.
    private func writeV3Store(at url: URL, periodID: UUID) throws {
        let schema = Schema(versionedSchema: HidayahSchemaV3.self)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = ModelContext(container)

        context.insert(HidayahSchemaV3.StoredBookmark(surahNumber: 67, numberInSurah: 1))
        context.insert(
            HidayahSchemaV3.StoredHaidPeriod(
                id: periodID,
                kindRawValue: BleedingKind.haid.rawValue,
                startDate: Date(timeIntervalSince1970: 0),
                endDate: nil,
                qadaResolvedYears: [],
                isGhuslAcknowledged: false
            )
        )
        try context.save()
    }

    /// Writes a store with the shipped V1 schema only, as an installed copy
    /// of the app from before the Qada tracker would have.
    private func writeV1Store(at url: URL, taskID: UUID) throws {
        let schema = Schema(versionedSchema: HidayahSchemaV1.self)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = ModelContext(container)

        context.insert(
            HidayahSchemaV1.StoredTask(
                id: taskID,
                name: "Fajr prayer",
                categoryID: "default_\(DefaultCategory.fajr.rawValue)",
                isCompleted: true,
                sortOrder: 0
            )
        )
        let day = HidayahSchemaV1.StoredDay(dayKey: "2026-11-01", payload: Data())
        day.completedCount = 4
        day.totalCount = 5
        day.points = 40
        context.insert(day)
        context.insert(HidayahSchemaV1.StoredBookmark(surahNumber: 18, numberInSurah: 10))
        try context.save()
    }

    /// Writes a store with the shipped V2 schema only, as an installed copy
    /// of the app from before Haid & Nifas would have.
    private func writeV2Store(at url: URL, taskID: UUID) throws {
        let schema = Schema(versionedSchema: HidayahSchemaV2.self)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = ModelContext(container)

        context.insert(
            HidayahSchemaV2.StoredTask(
                id: taskID,
                name: "Fajr prayer",
                categoryID: "default_\(DefaultCategory.fajr.rawValue)",
                isCompleted: false,
                sortOrder: 0
            )
        )
        context.insert(HidayahSchemaV2.StoredBookmark(surahNumber: 36, numberInSurah: 1))
        context.insert(HidayahSchemaV2.StoredQadaYear(hijriYear: 1446, owedDays: 7))
        context.insert(
            HidayahSchemaV2.StoredQadaFast(
                id: UUID(),
                date: Date(timeIntervalSince1970: 0),
                hijriYear: 1446
            )
        )
        try context.save()
    }
}
