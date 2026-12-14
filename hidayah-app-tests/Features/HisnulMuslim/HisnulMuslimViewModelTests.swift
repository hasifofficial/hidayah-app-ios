//
//  HisnulMuslimViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HisnulMuslimViewModelTests: XCTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
    }

    private func makeViewModel(
        loader: FakeHisnLoader = FakeHisnLoader(),
        bookmarkStore: HidayahStore = makeInMemoryStore(),
        language: HisnLanguage = .english
    ) -> HisnulMuslimViewModel {
        HisnulMuslimViewModel(
            loader: loader,
            store: Storage.userDefaults,
            bookmarkStore: bookmarkStore,
            defaultLanguage: language
        )
    }

    // MARK: Bookmarks

    func test_toggleBookmark_should_bookmarkDua() throws {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.loadIfNeeded()
        let chapter = try XCTUnwrap(viewModel.chapter(id: 1))

        // Act
        viewModel.toggleBookmark(chapter.duas[1], in: chapter)

        // Assert
        XCTAssertTrue(viewModel.isBookmarked(chapter.duas[1]))
        XCTAssertFalse(viewModel.isBookmarked(chapter.duas[0]))
        XCTAssertEqual(viewModel.bookmarkedDuas.map(\.id), [2])
        XCTAssertEqual(viewModel.bookmarkedDuas.first?.number, 2)
    }

    func test_toggleBookmark_should_removeBookmark_when_alreadyBookmarked() throws {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.loadIfNeeded()
        let chapter = try XCTUnwrap(viewModel.chapter(id: 1))
        viewModel.toggleBookmark(chapter.duas[0], in: chapter)

        // Act
        viewModel.toggleBookmark(chapter.duas[0], in: chapter)

        // Assert
        XCTAssertFalse(viewModel.isBookmarked(chapter.duas[0]))
        XCTAssertTrue(viewModel.bookmarkedDuas.isEmpty)
    }

    func test_bookmarkedDuas_should_listNewestFirst() throws {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.loadIfNeeded()
        let waking = try XCTUnwrap(viewModel.chapter(id: 1))
        let mosque = try XCTUnwrap(viewModel.chapter(id: 12))

        // Act
        viewModel.toggleBookmark(waking.duas[0], in: waking)
        viewModel.toggleBookmark(mosque.duas[0], in: mosque)

        // Assert
        XCTAssertEqual(viewModel.bookmarkedDuas.map(\.id), [20, 1])
        XCTAssertEqual(viewModel.bookmarkedDuas.map(\.chapter.id), [12, 1])
    }

    func test_loadIfNeeded_should_readSavedBookmarks() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleHisnBookmark(HisnBookmark(duaID: 3, chapterID: 2))
        let viewModel = makeViewModel(bookmarkStore: store)

        // Act
        viewModel.loadIfNeeded()

        // Assert
        XCTAssertEqual(viewModel.bookmarkedDuas.map(\.dua.id), [3])
        XCTAssertEqual(viewModel.bookmarkedDuas.first?.chapter.title, "Supplication when wearing clothes")
    }

    func test_bookmarkedDuas_should_skipBookmark_when_duaIsNotInBook() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleHisnBookmark(HisnBookmark(duaID: 999, chapterID: 1))
        store.toggleHisnBookmark(HisnBookmark(duaID: 1, chapterID: 1))
        let viewModel = makeViewModel(bookmarkStore: store)

        // Act
        viewModel.loadIfNeeded()

        // Assert
        XCTAssertEqual(viewModel.bookmarks.count, 2)
        XCTAssertEqual(viewModel.bookmarkedDuas.map(\.id), [1])
    }

    func test_bookmarkedDuas_should_followLanguage() throws {
        // Arrange
        let loader = FakeHisnLoader()
        let viewModel = makeViewModel(loader: loader)
        viewModel.loadIfNeeded()
        let chapter = try XCTUnwrap(viewModel.chapter(id: 1))
        viewModel.toggleBookmark(chapter.duas[0], in: chapter)
        loader.chapters = [
            HisnChapter(id: 1, title: "Doa ketika bangun", arabicTitle: "", duas: [HisnFixtures.dua(id: 1, translation: "Segala puji")])
        ]

        // Act
        viewModel.setLanguage(.malay)

        // Assert
        XCTAssertEqual(viewModel.bookmarkedDuas.first?.chapter.title, "Doa ketika bangun")
        XCTAssertEqual(viewModel.bookmarkedDuas.first?.dua.translation, "Segala puji")
    }

    // MARK: Loading

    func test_loadIfNeeded_should_loadChaptersInLanguageOnce() {
        // Arrange
        let loader = FakeHisnLoader()
        let sut = makeViewModel(loader: loader, language: .malay)

        // Act
        sut.loadIfNeeded()
        sut.loadIfNeeded()

        // Assert
        XCTAssertTrue(sut.isLoaded)
        XCTAssertEqual(sut.chapters.map(\.id), [1, 2, 12])
        XCTAssertEqual(loader.requests, [.malay])
    }

    func test_loadIfNeeded_should_setError_when_loaderFails() {
        // Arrange
        let loader = FakeHisnLoader()
        loader.error = HisnLoadError.missingResource
        let sut = makeViewModel(loader: loader)

        // Act
        sut.loadIfNeeded()

        // Assert
        XCTAssertFalse(sut.isLoaded)
        XCTAssertEqual(sut.loadError, .missingResource)
        XCTAssertTrue(sut.chapters.isEmpty)
    }

    func test_loadIfNeeded_should_treatUnknownErrorAsCorrupt() {
        // Arrange
        let loader = FakeHisnLoader()
        loader.error = CocoaError(.fileReadUnknown)
        let sut = makeViewModel(loader: loader)

        // Act
        sut.loadIfNeeded()

        // Assert
        XCTAssertEqual(sut.loadError, .corrupt)
    }

    func test_retry_should_loadAgain_after_error() {
        // Arrange
        let loader = FakeHisnLoader()
        loader.error = HisnLoadError.corrupt
        let sut = makeViewModel(loader: loader)
        sut.loadIfNeeded()
        loader.error = nil

        // Act
        sut.retry()

        // Assert
        XCTAssertTrue(sut.isLoaded)
        XCTAssertNil(sut.loadError)
        XCTAssertEqual(sut.chapters.count, 3)
    }

    func test_chapter_should_findByNumber() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        let found = sut.chapter(id: 12)
        let missing = sut.chapter(id: 99)

        // Assert
        XCTAssertEqual(found?.title, "Supplication when entering the mosque")
        XCTAssertNil(missing)
    }

    // MARK: Language

    func test_init_should_useAppLanguage_when_nothingSaved() {
        // Arrange
        // A fresh store with nothing saved.

        // Act
        let sut = makeViewModel(language: .indonesian)

        // Assert
        XCTAssertEqual(sut.language, .indonesian)
    }

    func test_init_should_useSavedLanguage() {
        // Arrange
        HisnLanguage.malay.save(to: Storage.userDefaults)

        // Act
        let sut = makeViewModel(language: .english)

        // Assert
        XCTAssertEqual(sut.language, .malay)
    }

    func test_setLanguage_should_saveAndReloadInNewLanguage() {
        // Arrange
        let loader = FakeHisnLoader()
        let sut = makeViewModel(loader: loader, language: .english)
        sut.loadIfNeeded()

        // Act
        sut.setLanguage(.malay)

        // Assert
        XCTAssertEqual(sut.language, .malay)
        XCTAssertEqual(loader.requests, [.english, .malay])
        XCTAssertEqual(HisnLanguage.saved(in: Storage.userDefaults, fallback: .english), .malay)
        XCTAssertTrue(sut.isLoaded)
    }

    func test_setLanguage_should_notLoad_when_notLoadedYet() {
        // Arrange
        let loader = FakeHisnLoader()
        let sut = makeViewModel(loader: loader)

        // Act
        sut.setLanguage(.indonesian)

        // Assert
        XCTAssertTrue(loader.requests.isEmpty)
        XCTAssertFalse(sut.isLoaded)
    }

    func test_setLanguage_should_doNothing_when_languageIsSame() {
        // Arrange
        let loader = FakeHisnLoader()
        let sut = makeViewModel(loader: loader, language: .english)
        sut.loadIfNeeded()

        // Act
        sut.setLanguage(.english)

        // Assert
        XCTAssertEqual(loader.requests, [.english])
    }

    func test_setLanguage_should_retryLoad_after_error() {
        // Arrange
        let loader = FakeHisnLoader()
        loader.error = HisnLoadError.corrupt
        let sut = makeViewModel(loader: loader)
        sut.loadIfNeeded()
        loader.error = nil

        // Act
        sut.setLanguage(.malay)

        // Assert
        XCTAssertNil(sut.loadError)
        XCTAssertTrue(sut.isLoaded)
    }

    // MARK: Search

    func test_filteredChapters_should_returnAll_when_searchIsBlank() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        sut.searchText = "   "

        // Assert
        XCTAssertEqual(sut.filteredChapters.map(\.id), [1, 2, 12])
    }

    func test_filteredChapters_should_matchTitleIgnoringCase() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        sut.searchText = "MOSQUE"

        // Assert
        XCTAssertEqual(sut.filteredChapters.map(\.id), [12])
    }

    func test_filteredChapters_should_matchDuaTranslation() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        sut.searchText = "clothed"

        // Assert
        XCTAssertEqual(sut.filteredChapters.map(\.id), [2])
    }

    func test_filteredChapters_should_matchArabicTitle() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        sut.searchText = "المسجد"

        // Assert
        XCTAssertEqual(sut.filteredChapters.map(\.id), [12])
    }

    func test_filteredChapters_should_matchChapterNumber() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        sut.searchText = "12"

        // Assert
        XCTAssertEqual(sut.filteredChapters.map(\.id), [12])
    }

    func test_filteredChapters_should_beEmpty_when_nothingMatches() {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()

        // Act
        sut.searchText = "zzz"

        // Assert
        XCTAssertTrue(sut.filteredChapters.isEmpty)
    }

    // MARK: Sharing

    func test_shareText_should_includeReferenceAndChapterLink() throws {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()
        let chapter = try XCTUnwrap(sut.chapter(id: 1))

        // Act
        let text = sut.shareText(for: chapter.duas[0], in: chapter)

        // Assert
        XCTAssertEqual(
            text,
            "الْحَمْدُ لِلَّهِ 1\nPraise is to Allah [Hisnul Muslim · Upon waking up · Al-Bukhari [6312]]\n\nShared from Hidayah App\nhidayahapp://inAppDeeplink/hisn/1"
        )
    }

    func test_shareText_should_leaveOutReference_when_sourceHasNone() throws {
        // Arrange
        let sut = makeViewModel()
        sut.loadIfNeeded()
        let chapter = try XCTUnwrap(sut.chapter(id: 2))

        // Act
        let text = sut.shareText(for: chapter.duas[0], in: chapter)

        // Assert
        XCTAssertTrue(text.contains("[Hisnul Muslim · Supplication when wearing clothes]"))
    }
}
