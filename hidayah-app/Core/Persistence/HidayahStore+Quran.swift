//
//  HidayahStore+Quran.swift
//  hidayah-app
//
//  Quran notes and the last-read position. The note model lives in
//  HidayahStore.swift with the schema; this file is app-only.
//

import Foundation
import SwiftData

extension HidayahStore {
    // MARK: - Notes

    /// Every note, most recently edited first.
    func quranNotes() -> [QuranNote] {
        fetch(
            FetchDescriptor<StoredQuranNote>(
                sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
            )
        )
        .map(QuranNote.init)
    }

    func quranNotes(inSurah surahNumber: Int) -> [QuranNote] {
        fetch(
            FetchDescriptor<StoredQuranNote>(
                predicate: #Predicate { $0.surahNumber == surahNumber }
            )
        )
        .map(QuranNote.init)
    }

    func quranNote(surahNumber: Int, numberInSurah: Int) -> QuranNote? {
        storedQuranNote(surahNumber: surahNumber, numberInSurah: numberInSurah)
            .map(QuranNote.init)
    }

    /// Writes the ayah's note, editing the one already there. Text that is
    /// empty once trimmed deletes the note instead. Returns the saved note.
    @discardableResult
    func saveQuranNote(
        surahNumber: Int,
        numberInSurah: Int,
        text: String,
        now: Date = Date()
    ) -> QuranNote? {
        defer { NotificationCenter.default.post(name: .quranMarksDidChange, object: nil) }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let existing = storedQuranNote(
            surahNumber: surahNumber,
            numberInSurah: numberInSurah
        )

        guard !trimmed.isEmpty else {
            if let existing {
                context.delete(existing)
                save()
            }
            return nil
        }

        let stored: StoredQuranNote
        if let existing {
            existing.text = trimmed
            existing.updatedAt = now
            stored = existing
        } else {
            stored = StoredQuranNote(
                id: UUID(),
                surahNumber: surahNumber,
                numberInSurah: numberInSurah,
                text: trimmed,
                createdAt: now,
                updatedAt: now
            )
            context.insert(stored)
        }
        save()
        return QuranNote(stored)
    }

    func deleteQuranNote(id: UUID) {
        var descriptor = FetchDescriptor<StoredQuranNote>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1

        if let stored = fetch(descriptor).first {
            context.delete(stored)
            save()
            NotificationCenter.default.post(name: .quranMarksDidChange, object: nil)
        }
    }

    private func storedQuranNote(
        surahNumber: Int,
        numberInSurah: Int
    ) -> StoredQuranNote? {
        var descriptor = FetchDescriptor<StoredQuranNote>(
            predicate: #Predicate {
                $0.surahNumber == surahNumber && $0.numberInSurah == numberInSurah
            }
        )
        descriptor.fetchLimit = 1
        return fetch(descriptor).first
    }

    // MARK: - Last read

    /// Kept in shared preferences rather than the store: it changes on
    /// every scroll and is only ever one value.
    func quranLastRead() -> QuranLastRead? {
        Storage.loadObject(key: .quranLastRead)
    }

    func saveQuranLastRead(
        surahNumber: Int,
        numberInSurah: Int,
        now: Date = Date()
    ) {
        guard surahNumber > 0, numberInSurah > 0 else { return }

        let current = quranLastRead()
        guard current?.surahNumber != surahNumber
                || current?.numberInSurah != numberInSurah else {
            return
        }

        let lastRead = QuranLastRead(
            surahNumber: surahNumber,
            numberInSurah: numberInSurah,
            updatedAt: now
        )
        guard let data = try? JSONEncoder().encode(lastRead) else { return }
        Storage.save(.quranLastRead, data)
    }
}

private extension QuranNote {
    init(_ stored: StoredQuranNote) {
        self.init(
            id: stored.id,
            surahNumber: stored.surahNumber,
            numberInSurah: stored.numberInSurah,
            text: stored.text,
            createdAt: stored.createdAt,
            updatedAt: stored.updatedAt
        )
    }
}
