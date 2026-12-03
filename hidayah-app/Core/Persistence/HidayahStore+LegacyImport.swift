//
//  HidayahStore+LegacyImport.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/12/2026.
//

import Foundation
import SwiftData
import OSLog

/// Brings over the data Simple Quran 1.0–1.2 kept in App Group UserDefaults.
/// Those versions never used SwiftData: bookmarks lived under
/// `bookmarkRecitations` and the tracker under `trackerContext`, both as
/// JSON. Each key is removed only after its data is saved to the store, so
/// a failed import is retried on the next launch and nothing is lost.
extension HidayahStore {
    func importLegacyDataIfNeeded() {
        importLegacyBookmarks()
        importLegacyTracker()
    }

    // MARK: - Bookmarks

    private func importLegacyBookmarks() {
        guard let data = Storage.load(key: .bookmarkRecitations) as? Data else {
            return
        }
        guard let legacy = try? JSONDecoder().decode(
            [LegacySurahBookmark].self,
            from: data
        ) else {
            Self.legacyLogger.error("Could not decode 1.2 bookmarks; leaving them in place")
            return
        }

        var seenKeys = Set(fetch(FetchDescriptor<StoredBookmark>()).map(\.key))
        // 1.2 kept the newest bookmark first. The store lists bookmarks by
        // newest `createdAt`, so count back from now to keep that order.
        let now = Date()
        for (index, bookmark) in legacy.enumerated() {
            let key = "\(bookmark.surahNumber)-\(bookmark.numberInSurah)"
            guard seenKeys.insert(key).inserted else { continue }

            let stored = StoredBookmark(
                surahNumber: bookmark.surahNumber,
                numberInSurah: bookmark.numberInSurah
            )
            stored.createdAt = now.addingTimeInterval(-Double(index))
            context.insert(stored)
        }

        guard saveLegacyImport() else { return }
        Storage.delete(.bookmarkRecitations)
        Self.legacyLogger.notice("Imported \(legacy.count) bookmarks from 1.2")
    }

    // MARK: - Tracker

    private func importLegacyTracker() {
        guard let data = Storage.load(key: .trackerContext) as? Data else {
            return
        }

        // Only an install that has never saved tracker data in 2.0 takes
        // the old tasks. Anything already in the store is newer, so the old
        // key is left alone rather than merged in.
        guard fetchCount(StoredTask.self) == 0,
              fetchCount(StoredCategory.self) == 0 else {
            return
        }

        guard let legacy = try? JSONDecoder().decode(
            LegacyTrackerContext.self,
            from: data
        ) else {
            Self.legacyLogger.error("Could not decode 1.2 tracker; leaving it in place")
            return
        }

        // Tasks carry their custom category inline, so pick up any a task
        // uses that the category list missed.
        var categories: [LegacyCustomCategory] = []
        var categoryIDs = Set<UUID>()
        let referenced = legacy.tasks.compactMap { task -> LegacyCustomCategory? in
            if case .custom(let category) = task.category { return category }
            return nil
        }
        for category in legacy.customCategories + referenced
        where categoryIDs.insert(category.id).inserted {
            categories.append(category)
        }

        for (index, category) in categories.enumerated() {
            context.insert(
                StoredCategory(
                    id: category.id,
                    name: category.name,
                    icon: category.icon,
                    sortOrder: index
                )
            )
        }

        var taskIDs = Set<UUID>()
        var sortOrder = 0
        for task in legacy.tasks {
            guard let categoryID = task.category.storedID,
                  taskIDs.insert(task.id).inserted else {
                continue
            }

            // 1.2 kept no date for its ticks, so they cannot be placed on a
            // day. Start everything unticked instead of crediting stale
            // completions to today.
            context.insert(
                StoredTask(
                    id: task.id,
                    name: task.name,
                    categoryID: categoryID,
                    isCompleted: false,
                    sortOrder: sortOrder
                )
            )
            sortOrder += 1
        }

        guard saveLegacyImport() else { return }
        Storage.delete(.trackerContext)
        Self.legacyLogger.notice(
            "Imported \(sortOrder) tasks and \(categories.count) categories from 1.2"
        )
    }

    // MARK: - Helpers

    private static let legacyLogger = Logger(
        subsystem: "com.hasifofficial.simple-quran",
        category: "LegacyImport"
    )

    /// Saves the imported rows, or drops them so the next launch can retry
    /// with the old key still in place.
    private func saveLegacyImport() -> Bool {
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            Self.legacyLogger.error(
                "Failed to save 1.2 import: \(String(describing: error), privacy: .public)"
            )
            return false
        }
    }
}

// MARK: - 1.2 formats

// Frozen copies of the 1.2 types, decoded the way 1.2's synthesized
// Codable wrote them. They stay independent of the current models so a
// later change to those cannot break the import. Never edit them.

private struct LegacySurahBookmark: Decodable {
    let surahNumber: Int
    let numberInSurah: Int
}

private struct LegacyTrackerContext: Decodable {
    let tasks: [LegacyTask]
    let customCategories: [LegacyCustomCategory]
}

private struct LegacyTask: Decodable {
    let id: UUID
    let name: String
    let isCompleted: Bool
    let category: LegacyCategory
}

private struct LegacyCustomCategory: Decodable {
    let id: UUID
    let name: String
    let icon: String
}

private enum LegacyCategory: Decodable {
    /// The `DefaultCategory` raw value, e.g. "Upon Waking Up".
    case `default`(String)
    case custom(LegacyCustomCategory)

    /// The `Category.id` the store keeps, or nil for a default category
    /// this version no longer has.
    var storedID: String? {
        switch self {
        case .default(let rawValue):
            guard let category = DefaultCategory(rawValue: rawValue) else {
                return nil
            }
            return Category.default(category).id
        case .custom(let custom):
            return "custom_\(custom.id.uuidString)"
        }
    }
}
