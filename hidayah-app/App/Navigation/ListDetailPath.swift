//
//  ListDetailPath.swift
//  hidayah-app
//

import Foundation

/// A navigation path split for showing a list and what's open from it side
/// by side: the surah list and a surah, for example. Joined back together it
/// is the same path a phone pushes screen by screen, so folding a Duo keeps
/// everything open.
struct ListDetailPath: Equatable {
    /// Screens under the list, such as Explore.
    var before: [AppRoute]
    /// The first list, which the list pane starts from.
    var root: AppRoute
    /// Lists opened from it, such as bookmarks.
    var lists: [AppRoute]
    /// What the detail pane shows; empty until something is chosen.
    var detail: [AppRoute]

    /// Nil when the path isn't on a list.
    init?(_ path: [AppRoute]) {
        let start = path.prefix { $0 == .explore }.count
        guard start < path.count, path[start].isReadingList else { return nil }

        let rest = path[(start + 1)...]
        let detailStart = rest.firstIndex { !$0.isReadingList } ?? path.endIndex

        before = Array(path[..<start])
        root = path[start]
        lists = Array(rest[..<detailStart])
        detail = Array(path[detailStart...])
    }

    var path: [AppRoute] {
        before + [root] + lists + detail
    }
}

extension AppRoute {
    /// Lists that open something to read.
    var isReadingList: Bool {
        switch self {
        case .quranList, .bookmarkList, .noteList, .hisnulMuslim, .hisnBookmarks:
            return true
        default:
            return false
        }
    }
}
