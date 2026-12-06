//
//  QuranNoteListViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class QuranNoteListViewModelTests: XCTestCase {
    private var store: HidayahStore!
    private var catalog: SurahCatalog!

    override func setUp() {
        super.setUp()
        resetStorage()
        store = makeInMemoryStore()
        catalog = SurahCatalog(cacheURL: nil)
        catalog.store(VMFixtures.surahs)
    }

    override func tearDown() {
        store = nil
        catalog = nil
        super.tearDown()
    }

    private func makeViewModel() -> QuranNoteListViewModel {
        QuranNoteListViewModel(catalog: catalog, store: store)
    }

    private func seedNotes() {
        store.saveQuranNote(surahNumber: 2, numberInSurah: 255, text: "Read after every prayer", now: Date(timeIntervalSince1970: 100))
        store.saveQuranNote(surahNumber: 18, numberInSurah: 10, text: "Dua of the youths of the cave", now: Date(timeIntervalSince1970: 300))
        store.saveQuranNote(surahNumber: 18, numberInSurah: 1, text: "Friday reading", now: Date(timeIntervalSince1970: 200))
    }

    func test_refresh_should_listNotesWithSurahNamesNewestFirst() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()

        // Act
        vm.refresh()

        // Assert
        XCTAssertEqual(vm.notes.map(\.note.reference), ["18:10", "18:1", "2:255"])
        XCTAssertEqual(vm.notes.map(\.surahName), ["Al-Kahf", "Al-Kahf", "Al-Baqara"])
    }

    func test_refresh_should_fallBackToSurahNumber_when_catalogLacksSurah() {
        // Arrange
        store.saveQuranNote(surahNumber: 67, numberInSurah: 1, text: "Mulk")
        let vm = makeViewModel()

        // Act
        vm.refresh()

        // Assert
        XCTAssertEqual(vm.notes.map(\.surahName), ["Surah 67"])
    }

    func test_filteredNotes_should_matchNoteTextIgnoringCase() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()

        // Act
        vm.query = "CAVE"

        // Assert
        XCTAssertEqual(vm.filteredNotes.map(\.note.reference), ["18:10"])
    }

    func test_filteredNotes_should_matchSurahName() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()

        // Act
        vm.query = "baqara"

        // Assert
        XCTAssertEqual(vm.filteredNotes.map(\.note.reference), ["2:255"])
    }

    func test_filteredNotes_should_matchAyahReference() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()

        // Act
        vm.query = "18:10"

        // Assert
        XCTAssertEqual(vm.filteredNotes.map(\.note.reference), ["18:10"])
    }

    func test_filteredNotes_should_matchWholeSurah_when_queryIsSurahNumber() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()

        // Act
        vm.query = "18"

        // Assert
        XCTAssertEqual(vm.filteredNotes.map(\.note.reference), ["18:10", "18:1"])
    }

    func test_filteredNotes_should_listEverything_when_queryIsBlank() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()

        // Act
        vm.query = "   "

        // Assert
        XCTAssertEqual(vm.filteredNotes.count, 3)
        XCTAssertFalse(vm.isSearching)
    }

    func test_save_should_updateNoteAndMoveItToTop() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()
        let oldest = vm.notes.last!

        // Act
        vm.save("Protects from Shaytan", for: oldest)

        // Assert
        XCTAssertEqual(vm.notes.first?.note.reference, "2:255")
        XCTAssertEqual(vm.notes.first?.note.text, "Protects from Shaytan")
    }

    func test_delete_should_removeNote() {
        // Arrange
        seedNotes()
        let vm = makeViewModel()
        vm.refresh()

        // Act
        vm.delete(vm.notes[0])

        // Assert
        XCTAssertEqual(vm.notes.map(\.note.reference), ["18:1", "2:255"])
        XCTAssertEqual(store.quranNotes().count, 2)
    }
}
