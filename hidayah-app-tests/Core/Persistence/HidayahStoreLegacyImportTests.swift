//
//  HidayahStoreLegacyImportTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

/// Covers the one-time import of data that Simple Quran 1.0–1.2 kept in
/// App Group UserDefaults. The fixtures are the exact bytes 1.2's models
/// encode (built from the `1.2` tag), not output from the current models.
@MainActor
final class HidayahStoreLegacyImportTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("HidayahStoreLegacyImportTests-\(UUID().uuidString)")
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

    // MARK: - Bookmarks

    func test_init_should_importBookmarksNewestFirst() {
        // Arrange
        seedLegacy(.bookmarkRecitations, Fixture.bookmarks)

        // Act
        let store = makeInMemoryStore()

        // Assert
        XCTAssertEqual(
            store.bookmarks(),
            [
                SurahBookmark(surahNumber: 18, numberInSurah: 10),
                SurahBookmark(surahNumber: 2, numberInSurah: 255)
            ]
        )
    }

    func test_init_should_removeBookmarkKeyAfterImport() {
        // Arrange
        seedLegacy(.bookmarkRecitations, Fixture.bookmarks)

        // Act
        _ = makeInMemoryStore()

        // Assert
        XCTAssertNil(Storage.load(key: .bookmarkRecitations))
    }

    func test_init_should_skipBookmarksAlreadyInStore() throws {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        let first = makeFileStore(at: url)
        first.toggleBookmark(SurahBookmark(surahNumber: 2, numberInSurah: 255))
        seedLegacy(.bookmarkRecitations, Fixture.bookmarks)

        // Act
        let store = makeFileStore(at: url)

        // Assert
        XCTAssertEqual(store.bookmarks().count, 2)
        XCTAssertEqual(
            Set(store.bookmarks().map(\.surahNumber)),
            [2, 18]
        )
    }

    // MARK: - Tracker

    func test_init_should_importTrackerTasksInOrder() {
        // Arrange
        seedLegacy(.trackerContext, Fixture.tracker)

        // Act
        let store = makeInMemoryStore()

        // Assert
        let tasks = store.loadTrackerData().tasks
        XCTAssertEqual(tasks.map(\.id), [Fixture.fajrTaskID, Fixture.customTaskID])
        XCTAssertEqual(tasks.map(\.name), ["Fajr prayer", "Call mum"])
        XCTAssertEqual(tasks.first?.category, .default(.fajr))
    }

    func test_init_should_importCustomCategoriesWithTheirTasks() {
        // Arrange
        seedLegacy(.trackerContext, Fixture.tracker)

        // Act
        let store = makeInMemoryStore()

        // Assert
        let snapshot = store.loadTrackerData()
        let family = CustomCategory(id: Fixture.familyID, name: "Family", icon: "heart")
        XCTAssertEqual(snapshot.customCategories, [family])
        XCTAssertEqual(snapshot.tasks.last?.category, .custom(family))
    }

    func test_init_should_addCustomCategoryOnlyATaskReferences() {
        // Arrange
        seedLegacy(.trackerContext, Fixture.trackerWithOrphanCategory)

        // Act
        let store = makeInMemoryStore()

        // Assert
        let snapshot = store.loadTrackerData()
        XCTAssertEqual(snapshot.customCategories.map(\.name), ["Family"])
        XCTAssertEqual(snapshot.tasks.map(\.category.name), ["Family"])
    }

    func test_init_should_importTasksUnticked() {
        // Arrange
        seedLegacy(.trackerContext, Fixture.tracker)

        // Act
        let store = makeInMemoryStore()

        // Assert
        XCTAssertEqual(store.loadTrackerData().tasks.map(\.isCompleted), [false, false])
    }

    func test_init_should_removeTrackerKeyAfterImport() {
        // Arrange
        seedLegacy(.trackerContext, Fixture.tracker)

        // Act
        _ = makeInMemoryStore()

        // Assert
        XCTAssertNil(Storage.load(key: .trackerContext))
    }

    func test_init_should_leaveTrackerAloneWhenStoreAlreadyHasTasks() {
        // Arrange
        let url = directory.appendingPathComponent("Hidayah.store")
        makeFileStore(at: url).saveTasks([makeTask("Dhuha prayer", category: .default(.dhuha))])
        seedLegacy(.trackerContext, Fixture.tracker)

        // Act
        let store = makeFileStore(at: url)

        // Assert
        XCTAssertEqual(store.loadTrackerData().tasks.map(\.name), ["Dhuha prayer"])
        XCTAssertNotNil(Storage.load(key: .trackerContext))
    }

    func test_taskManager_should_showImportedTasksInsteadOfDefaults() {
        // Arrange
        seedLegacy(.trackerContext, Fixture.tracker)
        let store = makeInMemoryStore()

        // Act
        let manager = makeTaskManager(
            store: store,
            clock: TestClock(TestClock.date(year: 2026, month: 12, day: 2))
        )

        // Assert
        XCTAssertEqual(manager.tasks.map(\.name), ["Fajr prayer", "Call mum"])
    }

    // MARK: - Failures

    func test_init_should_keepKeysThatCannotBeDecoded() {
        // Arrange
        seedLegacy(.bookmarkRecitations, "not json")
        seedLegacy(.trackerContext, "{\"tasks\": 3}")

        // Act
        let store = makeInMemoryStore()

        // Assert
        XCTAssertNotNil(Storage.load(key: .bookmarkRecitations))
        XCTAssertNotNil(Storage.load(key: .trackerContext))
        XCTAssertTrue(store.bookmarks().isEmpty)
        XCTAssertTrue(store.loadTrackerData().tasks.isEmpty)
    }

    func test_init_should_keepKeysWhenStoreFailsToOpen() {
        // Arrange
        seedLegacy(.bookmarkRecitations, Fixture.bookmarks)
        seedLegacy(.trackerContext, Fixture.tracker)

        // Act
        _ = makeFailingStore()

        // Assert
        XCTAssertNotNil(Storage.load(key: .bookmarkRecitations))
        XCTAssertNotNil(Storage.load(key: .trackerContext))
    }

    func test_reconnectIfNeeded_should_importOnceStoreOpens() throws {
        // Arrange
        seedLegacy(.bookmarkRecitations, Fixture.bookmarks)
        var shouldFail = true
        let store = HidayahStore(makeContainer: {
            if shouldFail { throw CoreTestError.unavailable }
            return HidayahStore.makeInMemoryContainer()
        })
        shouldFail = false

        // Act
        store.reconnectIfNeeded()

        // Assert
        XCTAssertEqual(store.bookmarks().count, 2)
        XCTAssertNil(Storage.load(key: .bookmarkRecitations))
    }

    // MARK: - Helpers

    private func seedLegacy(_ key: Storage.StorageKey, _ json: String) {
        Storage.save(key, Data(json.utf8))
    }

    @discardableResult
    private func makeFileStore(at url: URL) -> HidayahStore {
        HidayahStore(makeContainer: {
            try HidayahStore.makeContainer(at: url)
        })
    }

    private enum Fixture {
        static let familyID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        static let fajrTaskID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
        static let customTaskID = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!

        /// 1.2 stored the newest bookmark first.
        static let bookmarks = """
        [{"surahNumber":18,"numberInSurah":10},{"surahNumber":2,"numberInSurah":255}]
        """

        static let tracker = """
        {"customCategories":[{"id":"11111111-1111-1111-1111-111111111111","icon":"heart","name":"Family"}],\
        "tasks":[{"name":"Fajr prayer","isCompleted":true,"category":{"default":{"_0":"Fajr (Dawn Prayer)"}},\
        "id":"22222222-2222-2222-2222-222222222222"},{"isCompleted":false,"name":"Call mum",\
        "id":"33333333-3333-3333-3333-333333333333","category":{"custom":{"_0":{"icon":"heart",\
        "id":"11111111-1111-1111-1111-111111111111","name":"Family"}}}}]}
        """

        /// A task whose custom category is missing from the category list.
        static let trackerWithOrphanCategory = """
        {"customCategories":[],"tasks":[{"isCompleted":false,"name":"Call mum",\
        "id":"33333333-3333-3333-3333-333333333333","category":{"custom":{"_0":{"icon":"heart",\
        "id":"11111111-1111-1111-1111-111111111111","name":"Family"}}}}]}
        """
    }
}
