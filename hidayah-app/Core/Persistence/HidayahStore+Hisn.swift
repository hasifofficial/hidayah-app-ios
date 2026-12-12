//
//  HidayahStore+Hisn.swift
//  hidayah-app
//
//  Hisnul Muslim bookmarks. The model lives in HidayahStore.swift with the
//  schema; this file is app-only.
//

import Foundation
import SwiftData

extension HidayahStore {
    /// Every bookmarked du'a, most recently bookmarked first.
    func hisnBookmarks() -> [HisnBookmark] {
        fetch(
            FetchDescriptor<StoredHisnBookmark>(
                sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
            )
        )
        .map { HisnBookmark(duaID: $0.duaID, chapterID: $0.chapterID) }
    }

    /// Bookmarks the du'a, or removes its bookmark if it has one. Returns
    /// every bookmark afterwards.
    @discardableResult
    func toggleHisnBookmark(
        _ bookmark: HisnBookmark,
        now: Date = Date()
    ) -> [HisnBookmark] {
        let duaID = bookmark.duaID
        var descriptor = FetchDescriptor<StoredHisnBookmark>(
            predicate: #Predicate { $0.duaID == duaID }
        )
        descriptor.fetchLimit = 1

        if let existing = try? context.fetch(descriptor).first {
            context.delete(existing)
        } else {
            context.insert(
                StoredHisnBookmark(
                    duaID: bookmark.duaID,
                    chapterID: bookmark.chapterID,
                    createdAt: now
                )
            )
        }
        save()
        return hisnBookmarks()
    }
}
