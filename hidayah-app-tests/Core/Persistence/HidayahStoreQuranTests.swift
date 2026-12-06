//
//  HidayahStoreQuranTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HidayahStoreQuranTests: XCTestCase {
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

    // MARK: - Notes

    func test_saveQuranNote_should_storeTrimmedNote() {
        // Arrange
        let now = Date(timeIntervalSince1970: 100)

        // Act
        let saved = store.saveQuranNote(
            surahNumber: 18,
            numberInSurah: 10,
            text: "  Seek refuge in Allah  \n",
            now: now
        )

        // Assert
        XCTAssertEqual(saved?.text, "Seek refuge in Allah")
        XCTAssertEqual(store.quranNotes().map(\.text), ["Seek refuge in Allah"])
        XCTAssertEqual(store.quranNote(surahNumber: 18, numberInSurah: 10)?.createdAt, now)
    }

    func test_saveQuranNote_should_editExistingNoteOnSameAyah() {
        // Arrange
        let first = store.saveQuranNote(
            surahNumber: 18,
            numberInSurah: 10,
            text: "First",
            now: Date(timeIntervalSince1970: 100)
        )

        // Act
        let edited = store.saveQuranNote(
            surahNumber: 18,
            numberInSurah: 10,
            text: "Second",
            now: Date(timeIntervalSince1970: 200)
        )

        // Assert
        XCTAssertEqual(store.quranNotes().count, 1)
        XCTAssertEqual(edited?.id, first?.id)
        XCTAssertEqual(edited?.text, "Second")
        XCTAssertEqual(edited?.createdAt, Date(timeIntervalSince1970: 100))
        XCTAssertEqual(edited?.updatedAt, Date(timeIntervalSince1970: 200))
    }

    func test_saveQuranNote_should_deleteNote_when_textIsBlank() {
        // Arrange
        store.saveQuranNote(surahNumber: 2, numberInSurah: 255, text: "Ayat al-Kursi")

        // Act
        let saved = store.saveQuranNote(surahNumber: 2, numberInSurah: 255, text: "   ")

        // Assert
        XCTAssertNil(saved)
        XCTAssertTrue(store.quranNotes().isEmpty)
    }

    func test_quranNotes_should_listMostRecentlyEditedFirst() {
        // Arrange
        store.saveQuranNote(surahNumber: 1, numberInSurah: 1, text: "A", now: Date(timeIntervalSince1970: 100))
        store.saveQuranNote(surahNumber: 2, numberInSurah: 1, text: "B", now: Date(timeIntervalSince1970: 300))
        store.saveQuranNote(surahNumber: 3, numberInSurah: 1, text: "C", now: Date(timeIntervalSince1970: 200))

        // Act
        let notes = store.quranNotes()

        // Assert
        XCTAssertEqual(notes.map(\.text), ["B", "C", "A"])
    }

    func test_quranNotesInSurah_should_returnOnlyThatSurah() {
        // Arrange
        store.saveQuranNote(surahNumber: 18, numberInSurah: 1, text: "Kahf 1")
        store.saveQuranNote(surahNumber: 18, numberInSurah: 10, text: "Kahf 10")
        store.saveQuranNote(surahNumber: 36, numberInSurah: 1, text: "Yaseen")

        // Act
        let notes = store.quranNotes(inSurah: 18)

        // Assert
        XCTAssertEqual(Set(notes.map(\.numberInSurah)), [1, 10])
    }

    func test_deleteQuranNote_should_removeNote() {
        // Arrange
        let note = store.saveQuranNote(surahNumber: 18, numberInSurah: 10, text: "Note")

        // Act
        store.deleteQuranNote(id: note!.id)

        // Assert
        XCTAssertNil(store.quranNote(surahNumber: 18, numberInSurah: 10))
    }

    // MARK: - Last read

    func test_quranLastRead_should_beNil_when_nothingRead() {
        // Arrange
        // Nothing to arrange beyond the clean state from setUp.

        // Act
        let lastRead = store.quranLastRead()

        // Assert
        XCTAssertNil(lastRead)
    }

    func test_saveQuranLastRead_should_keepLatestPosition() {
        // Arrange
        store.saveQuranLastRead(surahNumber: 2, numberInSurah: 5)

        // Act
        store.saveQuranLastRead(
            surahNumber: 18,
            numberInSurah: 10,
            now: Date(timeIntervalSince1970: 500)
        )

        // Assert
        XCTAssertEqual(
            store.quranLastRead(),
            QuranLastRead(surahNumber: 18, numberInSurah: 10, updatedAt: Date(timeIntervalSince1970: 500))
        )
    }

    func test_saveQuranLastRead_should_ignoreInvalidPosition() {
        // Arrange
        store.saveQuranLastRead(surahNumber: 18, numberInSurah: 10)

        // Act
        store.saveQuranLastRead(surahNumber: 18, numberInSurah: 0)

        // Assert
        XCTAssertEqual(store.quranLastRead()?.numberInSurah, 10)
    }
}
