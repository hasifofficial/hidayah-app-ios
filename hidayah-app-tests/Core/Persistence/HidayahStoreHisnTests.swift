//
//  HidayahStoreHisnTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HidayahStoreHisnTests: XCTestCase {
    private var store: HidayahStore!

    override func setUp() {
        super.setUp()
        resetStorage()
        store = makeInMemoryStore()
    }

    override func tearDown() {
        store = nil
        resetStorage()
        super.tearDown()
    }

    func test_hisnBookmarks_should_beEmpty_when_nothingBookmarked() {
        // Arrange / Act
        let bookmarks = store.hisnBookmarks()

        // Assert
        XCTAssertTrue(bookmarks.isEmpty)
    }

    func test_toggleHisnBookmark_should_addBookmark() {
        // Arrange
        let bookmark = HisnBookmark(duaID: 5, chapterID: 2)

        // Act
        let bookmarks = store.toggleHisnBookmark(bookmark)

        // Assert
        XCTAssertEqual(bookmarks, [bookmark])
        XCTAssertEqual(store.hisnBookmarks(), [bookmark])
    }

    func test_toggleHisnBookmark_should_removeBookmark_when_alreadyBookmarked() {
        // Arrange
        let bookmark = HisnBookmark(duaID: 5, chapterID: 2)
        store.toggleHisnBookmark(bookmark)

        // Act
        let bookmarks = store.toggleHisnBookmark(bookmark)

        // Assert
        XCTAssertTrue(bookmarks.isEmpty)
    }

    func test_hisnBookmarks_should_listNewestFirst() {
        // Arrange
        store.toggleHisnBookmark(HisnBookmark(duaID: 1, chapterID: 1), now: Date(timeIntervalSince1970: 100))
        store.toggleHisnBookmark(HisnBookmark(duaID: 40, chapterID: 9), now: Date(timeIntervalSince1970: 300))
        store.toggleHisnBookmark(HisnBookmark(duaID: 20, chapterID: 5), now: Date(timeIntervalSince1970: 200))

        // Act
        let ids = store.hisnBookmarks().map(\.duaID)

        // Assert
        XCTAssertEqual(ids, [40, 20, 1])
    }

    func test_toggleHisnBookmark_should_notTouchQuranBookmarks() {
        // Arrange
        store.toggleBookmark(SurahBookmark(surahNumber: 67, numberInSurah: 1))

        // Act
        store.toggleHisnBookmark(HisnBookmark(duaID: 1, chapterID: 1))

        // Assert
        XCTAssertEqual(store.bookmarks().map(\.surahNumber), [67])
        XCTAssertEqual(store.hisnBookmarks().map(\.duaID), [1])
    }
}
