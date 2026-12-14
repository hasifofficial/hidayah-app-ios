//
//  SearchViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class SearchViewTests: ViewsTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
        StubURLProtocol.reset()
    }

    private func makeViewModel(
        catalog: SurahCatalog = ViewsFixtures.loadedCatalog(),
        store: HidayahStore = makeInMemoryStore(),
        mathurat: FakeMathuratLoader = FakeMathuratLoader(entries: []),
        hisn: FakeHisnLoader = FakeHisnLoader(chapters: [])
    ) -> SearchViewModel {
        let clock = MathuratFixtures.clock(morning: true)
        let viewModel = SearchViewModel(
            surahService: makeStubbedSurahService(),
            catalog: catalog,
            store: store,
            mathuratLoader: mathurat,
            hisnLoader: hisn,
            hisnLanguage: { .english },
            now: { clock.now },
            calendar: TrackerDayKey.calendar
        )
        viewModel.loadIfNeeded()
        return viewModel
    }

    func test_searchView_should_showIdleStateWithoutKeyword() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Assert
        XCTAssertTrue(host.contains("Search Hidayah"))
        XCTAssertTrue(host.contains("Find surahs, your bookmarks and notes, and du'as."))
        XCTAssertFalse(host.contains("No Results"))
        XCTAssertFalse(host.contains("Al-Baqara"))
    }

    func test_searchView_should_showMatchingSurahsAndBookmarks() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleBookmark(SurahBookmark(surahNumber: 18, numberInSurah: 10))
        let viewModel = makeViewModel(store: store)
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        viewModel.updateKeyword("kahf")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(host.contains("Bookmark"))
        XCTAssertTrue(host.contains("Verse 10"))
        XCTAssertTrue(host.contains("Surah"))
        XCTAssertTrue(host.contains("Makkiyah • 110 verses"))
        XCTAssertFalse(host.contains("Al-Baqara"))
    }

    func test_searchView_should_showOnlySurahSectionWhenNoBookmarkMatches() {
        // Arrange
        let viewModel = makeViewModel()
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        viewModel.updateKeyword("baqara")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(host.contains("Madaniyah • 286 verses"))
        XCTAssertFalse(host.contains("Verse "))
    }

    func test_searchView_should_showEmptyStateWhenNothingMatches() {
        // Arrange
        let viewModel = makeViewModel()
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        viewModel.updateKeyword("zzz")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(host.contains("No Results"))
        XCTAssertTrue(host.contains("Try another word"))
        XCTAssertFalse(host.contains("Search Hidayah"))
    }

    func test_searchView_should_showPlaceholdersWhileLoading() async {
        // Arrange
        StubURLProtocol.handler = { _ in
            Thread.sleep(forTimeInterval: 0.6)
            throw URLError(.timedOut)
        }

        // Act
        let viewModel = makeViewModel(catalog: ViewsFixtures.emptyCatalog())
        let host = sceneHost(SearchView(viewModel: viewModel))
        host.pump(0.1)

        // Assert
        XCTAssertTrue(viewModel.isLoading)
        XCTAssertFalse(host.contains("No Results"))

        // Let the slow request finish so it does not delay later tests.
        await waitUntil(timeout: 5) { !viewModel.isLoading }
    }

    func test_searchView_should_callSelectionHandlers() {
        // Arrange
        let store = makeInMemoryStore()
        store.toggleBookmark(SurahBookmark(surahNumber: 18, numberInSurah: 10))
        let viewModel = makeViewModel(store: store)
        var selectedSurahs: [Int] = []
        var selectedBookmarks: [String] = []
        viewModel.onSelectSurah = { selectedSurahs.append($0.number ?? 0) }
        viewModel.onSelectBookmark = { selectedBookmarks.append($0.id) }
        viewModel.updateKeyword("kahf")
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        host.tap("Verse 10")
        host.tap("110 verses")

        // Assert
        XCTAssertEqual(selectedBookmarks, ["18-10"])
        XCTAssertEqual(selectedSurahs, [18])
    }

    func test_searchView_should_showMathuratSection_when_entryMatches() {
        // Arrange
        let viewModel = makeViewModel(mathurat: FakeMathuratLoader())
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        viewModel.updateKeyword("fatihah")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(host.contains("Al-Mathurat"))
        XCTAssertTrue(host.contains("Al Fatihah (1-7)"))
        XCTAssertTrue(host.contains("Aku berlindung 2"))
        XCTAssertFalse(host.contains("No Results"))
    }

    func test_searchView_should_showEmptyState_when_onlyMathuratTranslationMatches() {
        // Arrange
        let viewModel = makeViewModel(mathurat: FakeMathuratLoader())
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        viewModel.updateKeyword("berlindung")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(host.contains("Try another word"))
        XCTAssertFalse(host.contains("Al-Mathurat"))
    }

    func test_searchView_should_callMathuratHandler_when_entryIsTapped() {
        // Arrange
        let viewModel = makeViewModel(mathurat: FakeMathuratLoader())
        var selected: [Int] = []
        viewModel.onSelectMathurat = { selected.append($0.order) }
        viewModel.updateKeyword("fatihah")
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        host.tap("Al Fatihah (1-7)")

        // Assert
        XCTAssertEqual(selected, [2])
    }

    func test_searchView_should_showHisnSection_when_chapterTitleMatches() {
        // Arrange
        let viewModel = makeViewModel(hisn: FakeHisnLoader())
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        viewModel.updateKeyword("mosque")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(host.contains("Hisnul Muslim"))
        XCTAssertTrue(host.contains("Supplication when entering the mosque"))
        XCTAssertFalse(host.contains("No Results"))
    }

    func test_searchView_should_hideHisnSection_when_flagTurnsItOff() {
        // Arrange
        let viewModel = makeViewModel(hisn: FakeHisnLoader())
        let host = sceneHost(
            SearchView(viewModel: viewModel)
                .environment(\.featureAvailability, FeatureAvailability(disabled: [.hisn]))
        )

        // Act
        viewModel.updateKeyword("mosque")
        host.pump(0.2)

        // Assert
        XCTAssertFalse(host.contains("Supplication when entering the mosque"))
        XCTAssertTrue(host.contains("Try another word"))
    }

    func test_searchView_should_callHisnHandler_when_chapterIsTapped() {
        // Arrange
        let viewModel = makeViewModel(hisn: FakeHisnLoader())
        var selected: [Int] = []
        viewModel.onSelectHisn = { selected.append($0.id) }
        viewModel.updateKeyword("mosque")
        let host = sceneHost(SearchView(viewModel: viewModel))

        // Act
        host.tap("Supplication when entering the mosque")

        // Assert
        XCTAssertEqual(selected, [12])
    }
}
