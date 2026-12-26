//
//  AppRouter.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var homePath: [AppRoute] = []
    var readingPath: [AppRoute] = []
    var searchPath: [AppRoute] = []
    var trackerPath: [AppRoute] = []
    /// The order of the Al-Mathurat entry a deep link asked to show.
    var mathuratFocusOrder: Int?
    /// The edition a deep link's entry belongs to, switched to before
    /// scrolling to it.
    var mathuratFocusEdition: MathuratEdition?

    var savedHomePath: [AppRoute] = []
    var savedReadingPath: [AppRoute] = []
    var savedSearchPath: [AppRoute] = []
    var savedTrackerPath: [AppRoute] = []
    var settingsPresented = false
    /// The screen Settings opens on; empty for its list.
    var settingsPath: [SettingsRoute] = []
    var whatsNewPresented = false
    var errorMessage: String?
    /// The features the feature flags leave on. Opening a feature that is
    /// off does nothing.
    private(set) var availability: FeatureAvailability = .all

    func selectTab(
        _ tab: AppTab,
        clearingPaths: Bool = true
    ) {
        guard tab != selectedTab else { return }

        guard clearingPaths else {
            selectedTab = tab
            return
        }

        switch selectedTab {
        case .home:
            savedHomePath = homePath
        case .reading:
            savedReadingPath = readingPath
        case .tracker:
            savedTrackerPath = trackerPath
        case .search:
            savedSearchPath = searchPath
        }

        let restoredHomePath = savedHomePath
        let restoredReadingPath = savedReadingPath
        let restoredSearchPath = savedSearchPath
        let restoredTrackerPath = savedTrackerPath

        // NavigationSplitView cannot keep different route types in hidden
        // column stacks at the same time. Clear all paths before switching.
        homePath = []
        readingPath = []
        searchPath = []
        trackerPath = []

        selectedTab = tab

        switch tab {
        case .home:
            homePath = restoredHomePath
            savedHomePath = []
        case .reading:
            readingPath = restoredReadingPath
            savedReadingPath = []
        case .search:
            searchPath = restoredSearchPath
            savedSearchPath = []
        case .tracker:
            trackerPath = restoredTrackerPath
            savedTrackerPath = []
        }
    }

    /// The navigation path of the selected tab.
    var currentPath: [AppRoute] {
        get {
            switch selectedTab {
            case .home: homePath
            case .reading: readingPath
            case .tracker: trackerPath
            case .search: searchPath
            }
        }
        set {
            switch selectedTab {
            case .home: homePath = newValue
            case .reading: readingPath = newValue
            case .tracker: trackerPath = newValue
            case .search: searchPath = newValue
            }
        }
    }

    /// Opens `route` on the selected tab's stack. From a list shown beside
    /// something already open, a new reading replaces that, and another list
    /// goes over the first one, leaving the reading open.
    func push(_ route: AppRoute) {
        guard var split = ListDetailPath(currentPath), !split.detail.isEmpty else {
            currentPath.append(route)
            return
        }

        if route.isReadingList {
            split.lists.append(route)
        } else {
            split.detail = [route]
        }
        currentPath = split.path
    }

    /// Opens a feature from Explore or the Home shortcuts: screens push onto
    /// the current tab's stack, tab features switch tab.
    func open(_ feature: AppFeature) {
        guard availability.isEnabled(feature) else { return }

        switch feature.destination {
        case .route(let route):
            push(route)
        case .tab(let tab):
            selectTab(tab)
        }
    }

    /// Where each feature opened from the sidebar was left, so choosing it
    /// again returns to the same screen.
    private(set) var savedFeaturePaths: [AppFeature: [AppRoute]] = [:]

    /// The sidebar row matching the screen that is open. It follows the
    /// navigation paths, so deep links, Home shortcuts and folding a Duo
    /// all keep it right. Nil on the Reading landing page, which has no row.
    var sidebarItem: SidebarItem? {
        switch selectedTab {
        case .home:
            return homePath.openFeature.map(SidebarItem.feature) ?? .home
        case .reading:
            return readingPath.openFeature.map(SidebarItem.feature)
        case .tracker:
            return .feature(.tracker)
        case .search:
            return .search
        }
    }

    /// Opens a sidebar row, returning to where its feature was left.
    func open(_ item: SidebarItem) {
        guard item != sidebarItem else { return }

        if case .feature(let feature) = sidebarItem {
            switch selectedTab {
            case .home:
                savedFeaturePaths[feature] = homePath.droppingExplore
            case .reading:
                savedFeaturePaths[feature] = readingPath
            case .tracker, .search:
                break
            }
        }

        switch item {
        case .home:
            selectTab(.home)
            // A feature left open on Home's stack has its own row.
            if homePath.openFeature != nil {
                homePath = []
            }
        case .search:
            selectTab(.search)
        case .feature(let feature):
            guard availability.isEnabled(feature) else { return }
            guard case .route(let route) = feature.destination else {
                selectTab(item.tab)
                return
            }
            let path = savedFeaturePaths[feature] ?? [route]
            if item.tab == .reading {
                openReading(path)
            } else {
                openHome(path)
            }
        }
    }

    /// Opens Settings straight on `route`, with the list behind it.
    func openSettings(at route: SettingsRoute) {
        settingsPath = [route]
        settingsPresented = true
    }

    /// Switches to the Home tab showing `path` on top of Home, replacing
    /// whatever that tab had open.
    func openHome(_ path: [AppRoute]) {
        selectTab(.home)
        savedHomePath = []
        homePath = path
    }

    /// Switches to the Reading tab showing `path` on top of the Reading
    /// landing page, replacing whatever that tab had open.
    func openReading(_ path: [AppRoute]) {
        selectTab(.reading)
        savedReadingPath = []
        readingPath = path
    }

    /// Applies new feature flags: closes screens of features turned off,
    /// and leaves a tab that is now hidden for Home.
    func apply(_ availability: FeatureAvailability) {
        guard availability != self.availability else { return }
        self.availability = availability

        homePath = availability.allowedPrefix(of: homePath)
        readingPath = availability.allowedPrefix(of: readingPath)
        searchPath = availability.allowedPrefix(of: searchPath)
        trackerPath = availability.allowedPrefix(of: trackerPath)
        savedHomePath = availability.allowedPrefix(of: savedHomePath)
        savedReadingPath = availability.allowedPrefix(of: savedReadingPath)
        savedSearchPath = availability.allowedPrefix(of: savedSearchPath)
        savedTrackerPath = availability.allowedPrefix(of: savedTrackerPath)
        savedFeaturePaths = savedFeaturePaths.filter { availability.isEnabled($0.key) }

        if !availability.isEnabled(.mathurat) {
            mathuratFocusOrder = nil
            mathuratFocusEdition = nil
        }
        if !availability.isVisible(selectedTab) {
            selectTab(.home)
        }
    }

    /// Opens Al-Mathurat in the Reading tab, switched to `edition` and
    /// scrolled to the entry with `focusOrder` when given.
    func openMathurat(edition: MathuratEdition? = nil, focusOrder: Int? = nil) {
        openReading([.mathurat])
        mathuratFocusEdition = edition
        mathuratFocusOrder = focusOrder
    }

    /// Opens Hisnul Muslim in the Reading tab, on the chapter numbered
    /// `chapter` when given.
    func openHisnulMuslim(chapter: Int? = nil) {
        openReading([.hisnulMuslim] + (chapter.map { [.hisnChapter(id: $0)] } ?? []))
    }
}

enum AppRoute: Hashable {
    case explore
    case quranList
    case mathurat
    case hisnulMuslim
    case hisnChapter(id: Int)
    case hisnBookmarks
    case tasbih
    case qibla
    case rakaat
    case qadaFasting
    case haid
    case haidCalendar
    case prayerTimes
    case surahDetail(
        surahNumber: Int,
        title: String?,
        bookmarkedAyah: Int?
    )
    case trackerCalendar
    case trackerAchievements
    case trackerLevels
    case trackerDay(dayKey: String)
    case bookmarkList
    case noteList
}

extension [AppRoute] {
    /// The path without a leading Explore, which only lists the features.
    var droppingExplore: [AppRoute] {
        Array(drop { $0 == .explore })
    }

    /// The feature whose main screen the path starts with, if any. A surah
    /// opened straight from Home, for example, still belongs to Home.
    var openFeature: AppFeature? {
        guard let first = droppingExplore.first else { return nil }
        return AppFeature.allCases.first { $0.destination == .route(first) }
    }
}

enum SettingsRoute: Hashable {
    case homeShortcuts
    case trackerSettings
    case manageCategories
    case widgetGuide
    case prayerSettings
    case prayerNotifications
    case prayerAdjustments
    case prayerPlace
    case quranSettings
    case mathuratSettings
    case hisnSettings
}
