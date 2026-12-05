//
//  FeatureAvailability.swift
//  hidayah-app
//

import SwiftUI

/// Which main features the feature flags turn off, handed down the view
/// tree so every entry point can hide them. Everything shows by default,
/// so screens shown on their own (previews, tests) need no setup.
struct FeatureAvailability: Equatable, Sendable {
    var disabled: Set<AppFeature> = []
    /// Features the flags allow but the user has turned off in Settings
    /// (Haid & Nifas until she turns it on).
    var hiddenByUser: Set<AppFeature> = []

    static let all = FeatureAvailability()

    func isEnabled(_ feature: AppFeature) -> Bool {
        !disabled.contains(feature) && !hiddenByUser.contains(feature)
    }

    /// Whether the flags allow `feature`, whatever the user chose. Settings
    /// uses it to offer the switch that turns the feature on.
    func isAllowedByFlags(_ feature: AppFeature) -> Bool {
        !disabled.contains(feature)
    }

    /// This availability with `feature` hidden when `hidden` is true.
    func hiding(_ feature: AppFeature, when hidden: Bool) -> FeatureAvailability {
        var copy = self
        if hidden {
            copy.hiddenByUser.insert(feature)
        } else {
            copy.hiddenByUser.remove(feature)
        }
        return copy
    }

    /// The features Explore lists, in Explore order.
    var exploreFeatures: [AppFeature] {
        AppFeature.allCases.filter(isEnabled)
    }

    /// A tab shows while any feature in it is on. Home always shows.
    func isVisible(_ tab: AppTab) -> Bool {
        switch tab {
        case .home:
            return true
        case .reading, .search:
            return isEnabled(.quran) || isEnabled(.mathurat)
        case .tracker:
            return isEnabled(.tracker)
        }
    }

    var visibleTabs: [AppTab] {
        AppTab.allCases.filter(isVisible)
    }

    /// Whether `route` belongs to a feature that is on. Explore belongs to
    /// none, so it always shows.
    func allows(_ route: AppRoute) -> Bool {
        route.feature.map(isEnabled) ?? true
    }

    /// `path` cut back to just before its first screen whose feature is off.
    func allowedPrefix(of path: [AppRoute]) -> [AppRoute] {
        Array(path.prefix { allows($0) })
    }
}

extension AppRoute {
    /// The main feature this screen belongs to.
    var feature: AppFeature? {
        switch self {
        case .explore:
            return nil
        case .quranList, .surahDetail, .bookmarkList:
            return .quran
        case .mathurat:
            return .mathurat
        case .tasbih:
            return .tasbih
        case .qibla:
            return .qibla
        case .rakaat:
            return .rakaat
        case .qadaFasting:
            return .qada
        case .haid, .haidCalendar:
            return .haid
        case .prayerTimes:
            return .prayer
        case .trackerCalendar, .trackerAchievements, .trackerLevels, .trackerDay:
            return .tracker
        }
    }
}

extension EnvironmentValues {
    @Entry var featureAvailability: FeatureAvailability = .all
    /// The What's New release Settings offers, as the feature flags allow
    /// it; nil hides the row.
    @Entry var whatsNewRelease: WhatsNewRelease? = .current
}
