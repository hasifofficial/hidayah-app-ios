//
//  MushafViewModelAyahTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

/// Serves made-up audio links: surah 1 has 7 ayahs, surah 2 has 9 and
/// the rest 3.
final class FakeRecitationSource: MushafRecitationSource, @unchecked Sendable {
    var fails = false
    private(set) var requestedSurahs: [Int] = []

    func audioURLs(surah: Int, recitationId: String) async throws -> [Int: URL] {
        requestedSurahs.append(surah)
        if fails { throw URLError(.notConnectedToInternet) }
        let count = [1: 7, 2: 9][surah] ?? 3
        return Dictionary(uniqueKeysWithValues: (1...count).map {
            ($0, URL(string: "https://audio.test/\(surah)/\($0).mp3")!)
        })
    }
}

@MainActor
final class FakeAudioPlayer: MushafAudioPlaying {
    private(set) var played: [URL] = []
    private(set) var isPaused = false
    private(set) var stopCount = 0
    private var onFinish: (@MainActor () -> Void)?

    func play(_ url: URL, onFinish: @escaping @MainActor () -> Void) {
        played.append(url)
        isPaused = false
        self.onFinish = onFinish
    }

    func pause() { isPaused = true }
    func resume() { isPaused = false }
    func stop() { stopCount += 1 }

    func finish() { onFinish?() }
}

@MainActor
final class MushafViewModelAyahTests: XCTestCase {
    typealias Ayah = MushafLayout.AyahReference

    private var store: HidayahStore!
    private var source: FakeRecitationSource!
    private var player: FakeAudioPlayer!

    override func setUp() {
        super.setUp()
        store = makeInMemoryStore()
        source = FakeRecitationSource()
        player = FakeAudioPlayer()
    }

    private func makeViewModel() -> MushafViewModel {
        let player = player!
        let viewModel = MushafViewModel(
            surahNumber: 2,
            loader: FakeMushafLoader(),
            catalog: SurahCatalog(cacheURL: nil),
            store: store,
            recitation: source,
            audioPlayer: { player }
        )
        viewModel.loadIfNeeded()
        return viewModel
    }

    private func url(_ surah: Int, _ ayah: Int) -> URL {
        URL(string: "https://audio.test/\(surah)/\(ayah).mp3")!
    }

    // MARK: Selection

    func test_select_should_highlightTheAyah() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.select(Ayah(surah: 2, ayah: 3))

        // Assert
        XCTAssertEqual(viewModel.selectedAyah, Ayah(surah: 2, ayah: 3))
        XCTAssertEqual(viewModel.highlightedAyah, Ayah(surah: 2, ayah: 3))
    }

    func test_tapPage_should_clearSelection_withoutHidingBars() {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.select(Ayah(surah: 2, ayah: 3))

        // Act
        viewModel.tapPage()

        // Assert
        XCTAssertNil(viewModel.selectedAyah)
        XCTAssertFalse(viewModel.isChromeHidden)
    }

    func test_tapPage_should_hideBars_when_nothingIsSelected() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.tapPage()

        // Assert
        XCTAssertTrue(viewModel.isChromeHidden)
    }

    func test_title_should_nameSurahAndAyah() {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        let title = viewModel.title(for: Ayah(surah: 2, ayah: 3))

        // Assert
        XCTAssertTrue(title.hasSuffix("3"), title)
    }

    // MARK: Bookmarks and notes

    func test_toggleBookmark_should_bookmarkTheAyahAndItsPage() {
        // Arrange
        let viewModel = makeViewModel()
        let ayah = Ayah(surah: 2, ayah: 7)

        // Act
        viewModel.toggleBookmark(ayah)

        // Assert
        XCTAssertTrue(viewModel.isBookmarked(ayah))
        XCTAssertTrue(viewModel.isBookmarked(page: 3))
        XCTAssertEqual(store.bookmarks(), [SurahBookmark(surahNumber: 2, numberInSurah: 7)])
    }

    func test_toggleBookmark_should_remove_when_alreadyBookmarked() {
        // Arrange
        let viewModel = makeViewModel()
        let ayah = Ayah(surah: 2, ayah: 7)
        viewModel.toggleBookmark(ayah)

        // Act
        viewModel.toggleBookmark(ayah)

        // Assert
        XCTAssertFalse(viewModel.isBookmarked(ayah))
        XCTAssertTrue(store.bookmarks().isEmpty)
    }

    func test_saveNote_should_markTheAyah() {
        // Arrange
        let viewModel = makeViewModel()
        let ayah = Ayah(surah: 2, ayah: 4)
        let target = viewModel.noteTarget(for: ayah)

        // Act
        viewModel.saveNote("Reflect", for: target)

        // Assert
        XCTAssertTrue(viewModel.hasNote(ayah))
        XCTAssertEqual(viewModel.noteTarget(for: ayah).existingText, "Reflect")
    }

    func test_deleteNote_should_unmarkTheAyah() {
        // Arrange
        let viewModel = makeViewModel()
        let ayah = Ayah(surah: 2, ayah: 4)
        viewModel.saveNote("Reflect", for: viewModel.noteTarget(for: ayah))

        // Act
        viewModel.deleteNote(for: viewModel.noteTarget(for: ayah))

        // Assert
        XCTAssertFalse(viewModel.hasNote(ayah))
    }

    func test_loading_should_markAyahsSavedInListMode() {
        // Arrange
        store.toggleBookmark(SurahBookmark(surahNumber: 2, numberInSurah: 2))
        store.saveQuranNote(surahNumber: 2, numberInSurah: 3, text: "From the list")

        // Act
        let viewModel = makeViewModel()

        // Assert
        XCTAssertTrue(viewModel.isBookmarked(Ayah(surah: 2, ayah: 2)))
        XCTAssertTrue(viewModel.hasNote(Ayah(surah: 2, ayah: 3)))
    }

    // MARK: Recitation

    func test_startRecitation_should_playTheAyah() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.select(Ayah(surah: 2, ayah: 3))

        // Act
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 3))
        await waitUntil { !self.player.played.isEmpty }

        // Assert
        XCTAssertEqual(player.played, [url(2, 3)])
        XCTAssertEqual(viewModel.recitingAyah, Ayah(surah: 2, ayah: 3))
        XCTAssertNil(viewModel.selectedAyah)
        XCTAssertEqual(viewModel.highlightedAyah, Ayah(surah: 2, ayah: 3))
    }

    func test_finishingAnAyah_should_playTheNext() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 3))
        await waitUntil { self.player.played.count == 1 }

        // Act
        player.finish()
        await waitUntil { self.player.played.count == 2 }

        // Assert
        XCTAssertEqual(player.played.last, url(2, 4))
        XCTAssertEqual(viewModel.recitingAyah, Ayah(surah: 2, ayah: 4))
        XCTAssertEqual(source.requestedSurahs, [2])
    }

    func test_recitation_should_turnThePage_when_itReadsPastIt() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 5))
        await waitUntil { self.player.played.count == 1 }
        XCTAssertEqual(viewModel.currentPage, 2)

        // Act
        player.finish()
        await waitUntil { self.player.played.count == 2 }

        // Assert
        XCTAssertEqual(viewModel.recitingAyah, Ayah(surah: 2, ayah: 6))
        XCTAssertEqual(viewModel.currentPage, 3)
    }

    func test_recitation_should_keepThePage_when_theNextIsOnTheSameSpread() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.showsSpread = true
        viewModel.jump(toPage: 3)
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 9))
        await waitUntil { self.player.played.count == 1 }

        // Act
        player.finish()
        await waitUntil { self.player.played.count == 2 }

        // Assert
        XCTAssertEqual(viewModel.recitingAyah, Ayah(surah: 3, ayah: 1))
        XCTAssertEqual(viewModel.currentPage, 3)
    }

    func test_recitation_should_goOnToTheNextSurah() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.startRecitation(from: Ayah(surah: 1, ayah: 7))
        await waitUntil { self.player.played.count == 1 }

        // Act
        player.finish()
        await waitUntil { self.player.played.count == 2 }

        // Assert
        XCTAssertEqual(player.played.last, url(2, 1))
        XCTAssertEqual(viewModel.currentPage, 2)
    }

    func test_recitation_should_stopAfterTheLastAyah() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.startRecitation(from: Ayah(surah: 114, ayah: 3))
        await waitUntil { self.player.played.count == 1 }

        // Act
        player.finish()

        // Assert
        XCTAssertNil(viewModel.recitingAyah)
        XCTAssertEqual(player.played.count, 1)
    }

    func test_recitation_should_reportFailure_when_audioCantLoad() async {
        // Arrange
        source.fails = true
        let viewModel = makeViewModel()

        // Act
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 3))
        await waitUntil { viewModel.recitationFailed }

        // Assert
        XCTAssertNil(viewModel.recitingAyah)
        XCTAssertTrue(player.played.isEmpty)
    }

    func test_toggleRecitationPause_should_pauseAndResume() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 3))
        await waitUntil { self.player.played.count == 1 }

        // Act
        viewModel.toggleRecitationPause()

        // Assert
        XCTAssertTrue(viewModel.isRecitationPaused)
        XCTAssertTrue(player.isPaused)

        // Act
        viewModel.toggleRecitationPause()

        // Assert
        XCTAssertFalse(viewModel.isRecitationPaused)
        XCTAssertFalse(player.isPaused)
    }

    func test_stopRecitation_should_stopTheAudio() async {
        // Arrange
        let viewModel = makeViewModel()
        viewModel.startRecitation(from: Ayah(surah: 2, ayah: 3))
        await waitUntil { self.player.played.count == 1 }

        // Act
        viewModel.stopRecitation()

        // Assert
        XCTAssertNil(viewModel.recitingAyah)
        XCTAssertGreaterThan(player.stopCount, 0)
    }

    func test_startRecitationOnPage_should_beginAtItsFirstAyah() async {
        // Arrange
        let viewModel = makeViewModel()

        // Act
        viewModel.startRecitation(onPage: 3)
        await waitUntil { self.player.played.count == 1 }

        // Assert
        XCTAssertEqual(player.played, [url(2, 6)])
    }
}
