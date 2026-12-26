//
//  SidebarItem.swift
//  hidayah-app
//

import Foundation

/// A row in the sidebar shown on wide screens (iPad, unfolded iPhone Duo).
/// It lists every feature, not just the tabs.
enum SidebarItem: Hashable {
    case home
    case search
    case feature(AppFeature)

    /// The tab whose navigation stack the item opens in, so folding a Duo
    /// back to the tab bar stays on the same screen.
    var tab: AppTab {
        switch self {
        case .home:
            return .home
        case .search:
            return .search
        case .feature(.quran), .feature(.mathurat), .feature(.hisn):
            return .reading
        case .feature(.tracker):
            return .tracker
        case .feature:
            return .home
        }
    }
}

/// The sidebar's groups of features, in display order.
enum SidebarSection: CaseIterable, Identifiable {
    case read
    case pray
    case track

    var id: Self { self }

    var title: String {
        switch self {
        case .read:
            return NSLocalizedString("sidebar_read_title", comment: "")
        case .pray:
            return NSLocalizedString("sidebar_pray_title", comment: "")
        case .track:
            return NSLocalizedString("sidebar_track_title", comment: "")
        }
    }

    var features: [AppFeature] {
        switch self {
        case .read:
            return [.quran, .mathurat, .hisn]
        case .pray:
            return [.prayer, .qibla, .rakaat, .tasbih]
        case .track:
            return [.tracker, .qada, .haid]
        }
    }
}
