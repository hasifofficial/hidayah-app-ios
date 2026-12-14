//
//  HisnulMuslimViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class HisnulMuslimViewTests: ViewsTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
    }

    private func makeViewModel(
        language: HisnLanguage = .english,
        bookmarkStore: HidayahStore = makeInMemoryStore()
    ) -> HisnulMuslimViewModel {
        HisnulMuslimViewModel(
            loader: FakeHisnLoader(),
            store: Storage.userDefaults,
            bookmarkStore: bookmarkStore,
            defaultLanguage: language
        )
    }

    func test_listView_should_notListBookmarksAmongChapters() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleHisnBookmark(HisnBookmark(duaID: 20, chapterID: 12))
        let viewModel = makeViewModel(bookmarkStore: store)

        // Act
        let host = sceneHost(
            NavigationStack {
                HisnulMuslimView(viewModel: viewModel, onSelect: { _ in }, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Assert
        XCTAssertFalse(host.contains("Chapter 12 · Du'a 1"))
        XCTAssertTrue(host.contains("Upon waking up"))
    }

    func test_listView_should_openBookmarks_when_bookmarkButtonTapped() {
        // Arrange
        let viewModel = makeViewModel()
        var openedBookmarks = 0
        let host = sceneHost(
            NavigationStack {
                HisnulMuslimView(
                    viewModel: viewModel,
                    onSelect: { _ in },
                    onOpenBookmarks: { openedBookmarks += 1 },
                    onOpenSettings: {}
                )
            }
        )
        host.pump(0.4)

        // Act
        host.tap("Bookmarks")
        host.pump(0.2)

        // Assert
        XCTAssertEqual(openedBookmarks, 1)
    }

    func test_bookmarkList_should_showEmptyState_when_noBookmarks() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        let host = sceneHost(
            NavigationStack {
                HisnBookmarkListView(viewModel: viewModel, onSelect: { _ in }, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("No Bookmarks Yet"))
    }

    func test_bookmarkList_should_showCountAndBookmarks() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleHisnBookmark(HisnBookmark(duaID: 20, chapterID: 12))
        let viewModel = makeViewModel(bookmarkStore: store)

        // Act
        let host = sceneHost(
            NavigationStack {
                HisnBookmarkListView(viewModel: viewModel, onSelect: { _ in }, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("1 saved du'a"))
        XCTAssertTrue(host.contains("Chapter 12 · Du'a 1"))
    }

    func test_bookmarkList_should_openChapterAtDua_when_bookmarkTapped() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleHisnBookmark(HisnBookmark(duaID: 20, chapterID: 12))
        let viewModel = makeViewModel(bookmarkStore: store)
        var opened: [Int] = []
        let host = sceneHost(
            NavigationStack {
                HisnBookmarkListView(
                    viewModel: viewModel,
                    onSelect: { opened.append($0.id) },
                    onOpenSettings: {}
                )
            }
        )
        host.pump(0.4)

        // Act
        host.tap("Chapter 12 · Du'a 1")
        host.pump(0.2)

        // Assert
        XCTAssertEqual(opened, [12])
        XCTAssertEqual(viewModel.focusedDuaID, 20)
    }

    func test_chapterView_should_toggleBookmark_when_bookmarkButtonTapped() throws {
        // Arrange
        let viewModel = makeViewModel()
        let host = sceneHost(
            NavigationStack {
                HisnChapterView(viewModel: viewModel, chapterID: 1, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Act
        host.tap("Bookmark du'a 2")
        host.pump(0.2)

        // Assert
        XCTAssertEqual(viewModel.bookmarkedDuas.map(\.id), [2])
        XCTAssertTrue(host.contains("Remove bookmark from du'a 2"))
    }

    func test_listView_should_showChosenLanguageInHeaderCard() {
        // Arrange
        let viewModel = makeViewModel(language: .malay)

        // Act
        let host = sceneHost(
            NavigationStack {
                HisnulMuslimView(viewModel: viewModel, onSelect: { _ in }, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("Bahasa Melayu"))
        XCTAssertTrue(host.contains("Upon waking up"))
    }

    func test_chapterView_should_showChosenLanguageInHeaderCard() {
        // Arrange
        let viewModel = makeViewModel(language: .indonesian)

        // Act
        let host = sceneHost(
            NavigationStack {
                HisnChapterView(viewModel: viewModel, chapterID: 1, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Assert
        XCTAssertTrue(host.contains("Bahasa Indonesia"))
        XCTAssertTrue(host.contains("Al-Bukhari [6312]"))
    }

    func test_chapterView_should_updateLanguageName_when_languageChanges() {
        // Arrange
        let viewModel = makeViewModel(language: .english)
        let host = sceneHost(
            NavigationStack {
                HisnChapterView(viewModel: viewModel, chapterID: 1, onOpenSettings: {})
            }
        )
        host.pump(0.4)

        // Act
        viewModel.setLanguage(.malay)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(host.contains("Bahasa Melayu"))
        XCTAssertFalse(host.contains("English"))
    }
}
