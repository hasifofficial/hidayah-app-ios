//
//  QuranNoteListViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

/// A note with the names of the surah it sits in, for lists and search.
struct QuranNoteItem: Identifiable, Hashable {
    let note: QuranNote
    let surahName: String
    let surahArabicName: String

    var id: UUID { note.id }

    /// "Al-Kahf · Ayah 10"
    var title: String {
        String(
            format: NSLocalizedString("quran_note_reference_format", comment: ""),
            surahName,
            note.numberInSurah
        )
    }

    var editorTarget: QuranNoteTarget {
        QuranNoteTarget(
            surahNumber: note.surahNumber,
            numberInSurah: note.numberInSurah,
            surahName: surahName,
            existingText: note.text
        )
    }

    /// Whether the note turns up for `query`: its text, the surah's name in
    /// either script, the surah number ("18") or a reference ("18:10",
    /// "18:" for the whole surah).
    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }

        if let surahNumber = Int(query) {
            return note.surahNumber == surahNumber
                || note.text.localizedStandardContains(query)
        }

        if query.contains(":") {
            let compact = query.replacingOccurrences(of: " ", with: "")
            if note.reference.hasPrefix(compact) {
                return true
            }
        }

        return note.text.localizedStandardContains(query)
            || surahName.localizedStandardContains(query)
            || surahArabicName.localizedStandardContains(query)
    }

    /// Pairs notes with surah names from the catalogue, falling back to
    /// "Surah 18" while it has not loaded.
    static func make(
        notes: [QuranNote],
        surahs: [SurahListResponse]
    ) -> [QuranNoteItem] {
        let surahsByNumber = Dictionary(
            surahs.compactMap { surah in surah.number.map { ($0, surah) } },
            uniquingKeysWith: { first, _ in first }
        )

        return notes.map { note in
            let surah = surahsByNumber[note.surahNumber]
            return QuranNoteItem(
                note: note,
                surahName: surah?.englishName ?? String(
                    format: NSLocalizedString("quran_mushaf_surah_fallback", comment: ""),
                    note.surahNumber
                ),
                surahArabicName: surah?.name ?? ""
            )
        }
    }
}

@MainActor
@Observable
final class QuranNoteListViewModel {
    /// Every note, most recently edited first.
    private(set) var notes: [QuranNoteItem] = []
    var query = ""

    @ObservationIgnored
    private let catalog: SurahCatalog

    @ObservationIgnored
    private let store: HidayahStore

    init(
        catalog: SurahCatalog = .shared,
        store: HidayahStore = .shared
    ) {
        self.catalog = catalog
        self.store = store
    }

    var filteredNotes: [QuranNoteItem] {
        notes.filter { $0.matches(query) }
    }

    var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Re-reads notes, which the reader may have changed.
    func refresh() {
        notes = QuranNoteItem.make(
            notes: store.quranNotes(),
            surahs: catalog.surahs
        )
    }

    func save(_ text: String, for item: QuranNoteItem) {
        store.saveQuranNote(
            surahNumber: item.note.surahNumber,
            numberInSurah: item.note.numberInSurah,
            text: text
        )
        refresh()
    }

    func delete(_ item: QuranNoteItem) {
        store.deleteQuranNote(id: item.note.id)
        refresh()
    }
}
