//
//  RootViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import UIKit
import XCTest
@testable import hidayah_app

@MainActor
private final class SizeClassModel: ObservableObject {
    @Published var sizeClass: UserInterfaceSizeClass

    init(_ sizeClass: UserInterfaceSizeClass) {
        self.sizeClass = sizeClass
    }
}

private struct RootHarness: View {
    let root: RootView
    @ObservedObject var model: SizeClassModel

    var body: some View {
        root.environment(\.horizontalSizeClass, model.sizeClass)
    }
}

@MainActor
final class RootViewTests: ViewsTestCase {
    private var router: AppRouter!
    private var taskManager: TaskManager!
    private var sharedBookmarks: [SurahBookmark] = []
    /// Hisnul Muslim bookmarks already in the shared store, set aside so
    /// Home's bookmark tab starts the same every run, and put back after.
    private var savedHisnBookmarks: [HisnBookmark] = []

    override func setUp() {
        super.setUp()
        resetStorage()
        StubURLProtocol.reset()
        ViewsFixtures.route()
        SurahCatalog.shared.store(ViewsFixtures.loadedCatalog().surahs)
        router = AppRouter()
        taskManager = ViewsFixtures.makeTaskManager()
        sharedBookmarks = []
        savedHisnBookmarks = HidayahStore.shared.hisnBookmarks()
        for bookmark in savedHisnBookmarks {
            HidayahStore.shared.toggleHisnBookmark(bookmark)
        }
    }

    override func tearDown() {
        // Undo bookmarks added to the shared store used by RootView.
        for bookmark in sharedBookmarks {
            HidayahStore.shared.toggleBookmark(bookmark)
        }
        for bookmark in HidayahStore.shared.hisnBookmarks() {
            HidayahStore.shared.toggleHisnBookmark(bookmark)
        }
        // Oldest first, so they keep their order.
        for (offset, bookmark) in savedHisnBookmarks.reversed().enumerated() {
            HidayahStore.shared.toggleHisnBookmark(
                bookmark,
                now: Date().addingTimeInterval(Double(offset))
            )
        }
        super.tearDown()
    }

    private func addSharedBookmark(_ bookmark: SurahBookmark) {
        HidayahStore.shared.toggleBookmark(bookmark)
        sharedBookmarks.append(bookmark)
    }

    private func makeRoot(whatsNew: WhatsNewRelease? = nil) -> RootView {
        RootView(
            surahService: makeStubbedSurahService(),
            taskManager: taskManager,
            router: router,
            reflectionGenerator: UnavailableReflectionGenerator(),
            whatsNewRelease: whatsNew,
            qiblaSensor: FakeQiblaSensor(authorization: .notDetermined),
            featureFlags: makeAllFeaturesEnabledFlags()
        )
    }

    private func makeHost(
        sizeClass: UserInterfaceSizeClass = .compact,
        size: CGSize = CGSize(width: 402, height: 2400),
        whatsNew: WhatsNewRelease? = nil
    ) -> (ViewHost<RootHarness>, SizeClassModel) {
        let model = SizeClassModel(sizeClass)
        let host = sceneHost(
            RootHarness(root: makeRoot(whatsNew: whatsNew), model: model),
            size: size
        )
        host.pump(0.4)
        return (host, model)
    }

    // MARK: What's New

    func test_rootView_should_showWhatsNew_when_releaseIsUnseen() {
        // Arrange
        let release = WhatsNewRelease.current

        // Act
        let (host, _) = makeHost(size: CGSize(width: 402, height: 874), whatsNew: release)
        host.pump(until: { host.contains("What’s New") })

        // Assert
        XCTAssertTrue(router.whatsNewPresented)
        XCTAssertTrue(host.contains("Faster and More Reliable"))
    }

    func test_rootView_should_notShowWhatsNew_when_releaseWasSeen() {
        // Arrange
        let release = WhatsNewRelease.current
        release.markSeen()

        // Act
        let (host, _) = makeHost(size: CGSize(width: 402, height: 874), whatsNew: release)
        host.pump(0.6)

        // Assert
        XCTAssertFalse(router.whatsNewPresented)
        XCTAssertFalse(host.contains("Faster and More Reliable"))
    }

    // MARK: Compact tabs

    func test_rootView_should_showHomeTabWithTabBar() {
        // Arrange
        let tabs = ["Home", "Reading", "Tracker", "Search"]

        // Act
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Al-Kahf") })

        // Assert
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertTrue(host.contains("Assalamualaikum"))
        XCTAssertTrue(host.contains("Hidayah"))
        XCTAssertTrue(host.contains("tasks are waiting for you today"))
        XCTAssertTrue(host.labels().contains("Today"))
        XCTAssertTrue(host.contains("Istiqamah Tracker"))
        for tab in tabs {
            XCTAssertTrue(host.labels().contains { $0.hasPrefix(tab) }, "Missing tab \(tab)")
        }
    }

    func test_rootView_should_openBookmarkListFromHomeSeeAll() {
        // Arrange
        addSharedBookmark(SurahBookmark(surahNumber: 2, numberInSurah: 255))
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Verse 255") })

        // Act
        host.tap("See all bookmarks")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.homePath, [.bookmarkList])
    }

    func test_rootView_should_hideSeeMore_when_fiveOrFewerBookmarks() {
        // Arrange
        for ayah in 1...5 {
            addSharedBookmark(SurahBookmark(surahNumber: 18, numberInSurah: ayah))
        }

        // Act
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Verse 5") })

        // Assert
        XCTAssertFalse(host.contains("See more bookmarks"))
        XCTAssertTrue(host.contains("See all bookmarks"))
    }

    func test_rootView_should_openBookmarkListFromSeeMore() {
        // Arrange
        for ayah in 1...6 {
            addSharedBookmark(SurahBookmark(surahNumber: 18, numberInSurah: ayah))
        }
        let (host, _) = makeHost()
        host.pump(until: { host.contains("See more bookmarks") })

        // Act
        host.tap("See more bookmarks")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.homePath, [.bookmarkList])
    }

    func test_rootView_should_pushBookmarkedAyahFromHomeCard() {
        // Arrange
        addSharedBookmark(SurahBookmark(surahNumber: 2, numberInSurah: 255))
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Verse 255") })

        // Act
        host.tap("Al-Baqara, Verse 255")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(
            router.homePath,
            [.surahDetail(surahNumber: 2, title: "Al-Baqara", bookmarkedAyah: 255)]
        )
    }

    func test_rootView_should_showAtMostFiveBookmarksOnHome() {
        // Arrange
        for ayah in 1...6 {
            addSharedBookmark(SurahBookmark(surahNumber: 18, numberInSurah: ayah))
        }

        // Act
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Verse 1") })

        // Assert
        XCTAssertTrue(host.contains("Verse 5"))
        XCTAssertFalse(host.contains("Verse 6"))
        XCTAssertTrue(host.contains("See more bookmarks"))
    }

    func test_rootView_should_hideBookmarkSections_when_noBookmarks() {
        // Arrange
        let (host, _) = makeHost()

        // Act
        host.pump(until: { host.contains("Al-Kahf") })
        host.pump(0.3)

        // Assert
        XCTAssertFalse(host.labels().contains("Saved Ayahs"))
        XCTAssertFalse(host.labels().contains("Saved Du'as"))
        XCTAssertFalse(host.contains("See all bookmarks"))
        XCTAssertFalse(host.contains("See all saved du'as"))
    }

    func test_rootView_should_showBothBookmarkSectionsOnHome() {
        // Arrange
        addSharedBookmark(SurahBookmark(surahNumber: 2, numberInSurah: 255))
        HidayahStore.shared.toggleHisnBookmark(HisnBookmark(duaID: 19, chapterID: 12))

        // Act
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Supplication when going to the masjid") })

        // Assert
        XCTAssertTrue(host.labels().contains("Saved Ayahs"))
        XCTAssertTrue(host.labels().contains("Saved Du'as"))
        XCTAssertTrue(host.contains("Verse 255"))
        XCTAssertTrue(host.contains("Du'a 1"))
    }

    func test_rootView_should_showOnlyDuaSection_when_onlyHisnHasBookmarks() {
        // Arrange
        HidayahStore.shared.toggleHisnBookmark(HisnBookmark(duaID: 19, chapterID: 12))

        // Act
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Supplication when going to the masjid") })

        // Assert
        XCTAssertTrue(host.labels().contains("Saved Du'as"))
        XCTAssertFalse(host.labels().contains("Saved Ayahs"))
    }

    func test_rootView_should_openHisnChapterAtDuaFromHomeCard() {
        // Arrange
        HidayahStore.shared.toggleHisnBookmark(HisnBookmark(duaID: 19, chapterID: 12))
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Supplication when going to the masjid") })

        // Act
        host.tap("Supplication when going to the masjid, Du'a 1")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.homePath, [.hisnChapter(id: 12)])
    }

    func test_rootView_should_openHisnBookmarkListFromHomeSeeAll() {
        // Arrange
        HidayahStore.shared.toggleHisnBookmark(HisnBookmark(duaID: 19, chapterID: 12))
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Supplication when going to the masjid") })

        // Act
        host.tap("See all saved du'as")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.homePath, [.hisnBookmarks])
    }

    func test_rootView_should_openHisnBookmarkListFromSeeMore() {
        // Arrange
        // Du'as 1–4 are in chapter 1, 5 in chapter 2 and 6 in chapter 3.
        for (duaID, chapterID) in [(1, 1), (2, 1), (3, 1), (4, 1), (5, 2), (6, 3)] {
            HidayahStore.shared.toggleHisnBookmark(HisnBookmark(duaID: duaID, chapterID: chapterID))
        }
        let (host, _) = makeHost()
        host.pump(until: { host.contains("See more saved du'as") })

        // Act
        host.tap("See more saved du'as")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.homePath, [.hisnBookmarks])
    }

    func test_rootView_should_pushQuickAccessSurahOnHomeStack() {
        // Arrange
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Al-Kahf") })

        // Act
        host.tap("Al-Kahf")
        host.pump(until: { host.contains("Arabic 1") })

        // Assert
        XCTAssertEqual(
            router.homePath,
            [.surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: nil)]
        )
    }

    func test_rootView_should_openExploreAndFeatureFromHome() {
        // Arrange
        let (host, _) = makeHost()
        host.pump(until: { host.contains("All features") })

        // Act
        host.tap("All features")
        host.pump(until: { host.contains("The Holy Quran") })
        let afterExplore = router.homePath
        host.tap("The Holy Quran")
        host.pump(until: { host.contains("All Surahs") })

        // Assert
        XCTAssertEqual(afterExplore, [.explore])
        XCTAssertEqual(router.homePath, [.explore, .quranList])
        XCTAssertTrue(host.contains("Istiqamah Tracker"))
    }

    func test_rootView_should_pushTasbihFromHomeShortcut() {
        // Arrange
        let (host, _) = makeHost()
        host.pump(until: { host.contains("All features") })

        // Act
        host.tap("Tasbih")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.homePath, [.tasbih])
    }

    func test_rootView_should_openTrackerTabFromHome() {
        // Arrange
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Istiqamah Tracker") })

        // Act
        host.tap("Istiqamah Tracker")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.selectedTab, .tracker)
    }

    func test_rootView_should_openQuranAndMathuratFromReading() {
        // Arrange
        router.selectTab(.reading)
        let (host, _) = makeHost()
        host.pump(until: { host.contains("The Holy Quran") })

        // Act
        host.tap("The Holy Quran")
        host.pump(until: { host.contains("All Surahs") })
        let afterQuran = router.readingPath
        router.readingPath = []
        host.pump(0.4)
        host.tap("Morning and evening")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(afterQuran, [.quranList])
        XCTAssertEqual(router.readingPath, [.mathurat])
    }

    func test_rootView_should_selectTabFromTabBar() {
        // Arrange
        let (host, _) = makeHost()

        // Act
        host.selectTabBarItem("Search")
        let afterSearch = router.selectedTab
        host.selectTabBarItem("Tracker")

        // Assert
        XCTAssertEqual(afterSearch, .search)
        XCTAssertEqual(router.selectedTab, .tracker)
    }

    func test_rootView_should_pushSurahDetailWhenSurahTapped() {
        // Arrange
        router.selectTab(.reading)
        router.readingPath = [.quranList]
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Al-Kahf") })

        // Act
        host.tap("18, Al-Kahf")
        host.pump(until: { host.contains("Arabic 1") })

        // Assert
        XCTAssertEqual(
            router.readingPath,
            [.quranList, .surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: nil)]
        )
        XCTAssertTrue(host.contains("Arabic 1"))
    }

    func test_rootView_should_openBookmarksAndPushBookmarkedAyah() {
        // Arrange
        addSharedBookmark(SurahBookmark(surahNumber: 2, numberInSurah: 255))
        router.selectTab(.reading)
        router.readingPath = [.quranList]
        let (host, _) = makeHost()
        host.pump(until: { host.contains("All Surahs") })

        // Act
        host.tap("Bookmarks")
        host.pump(until: { host.contains("Verse 255") })
        host.tap("Verse 255")
        host.pump(0.3)

        // Assert
        XCTAssertEqual(
            router.readingPath,
            [
                .quranList,
                .bookmarkList,
                .surahDetail(surahNumber: 2, title: "Al-Baqara", bookmarkedAyah: 255)
            ]
        )
    }

    func test_rootView_should_openSettingsFromEveryTabToolbar() {
        for tab in AppTab.allCases {
            // Arrange
            router.selectTab(tab)
            router.settingsPresented = false
            let (host, _) = makeHost()

            // Act
            host.tap("More")
            host.pump(0.2)

            // Assert
            XCTAssertTrue(router.settingsPresented, "Settings not opened from \(tab)")
            host.tearDown()
        }
    }

    func test_rootView_should_openSettingsFromBookmarkList() {
        // Arrange
        router.selectTab(.reading)
        router.readingPath = [.bookmarkList]
        let (host, _) = makeHost()

        // Act
        host.tapLast("More")
        host.pump(0.2)

        // Assert
        XCTAssertTrue(router.settingsPresented)
    }

    private let destinationChecks: [(AppRoute, String)] = [
        (.explore, "Build your daily Istiqamah routine."),
        (.tasbih, "Tap anywhere to count"),
        (.qibla, "Allow Location"),
        (.quranList, "All Surahs"),
        (.surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: nil), "Arabic 1"),
        (.bookmarkList, "You have no bookmarks"),
        (.trackerCalendar, "Tracker Calendar"),
        (.trackerAchievements, "Achievements"),
        (.trackerLevels, "How to earn points"),
        (.trackerDay(dayKey: "2026-11-03"), "Daily Progress")
    ]

    func test_rootView_should_renderEveryReadingDestination() {
        // Arrange
        router.selectTab(.reading)
        let (host, _) = makeHost()
        var missing: [String] = []

        for (route, text) in destinationChecks {
            // Act
            router.readingPath = [route]
            if !host.pump(until: { host.contains(text) }) {
                missing.append(text)
            }
            router.readingPath = []
            host.pump(0.4)
        }

        // Assert
        XCTAssertEqual(missing, [])
    }

    func test_rootView_should_renderEveryTrackerDestination() {
        // Arrange
        router.selectTab(.tracker)
        let (host, _) = makeHost()
        var missing: [String] = []

        for (route, text) in destinationChecks {
            // Act
            router.trackerPath = [route]
            if !host.pump(until: { host.contains(text) }) {
                missing.append(text)
            }
            router.trackerPath = []
            host.pump(0.4)
        }

        // Assert
        XCTAssertEqual(missing, [])
    }

    func test_rootView_should_renderSearchDestinations() {
        // Arrange
        router.selectTab(.search)
        let (host, _) = makeHost()

        // Act
        router.searchPath = [.bookmarkList]
        let shown = host.pump(until: { host.contains("You have no bookmarks") })

        // Assert
        XCTAssertTrue(shown)
    }

    func test_rootView_should_pushTrackerScreensFromToolbar() {
        // Arrange
        router.selectTab(.tracker)
        let (host, _) = makeHost()

        // Act
        host.tap("Calendar")
        let afterCalendar = router.trackerPath
        router.trackerPath = []
        host.pump(0.3)
        host.tap(host.trophyLabel)
        let afterAchievements = router.trackerPath

        // Assert
        XCTAssertEqual(afterCalendar, [.trackerCalendar])
        XCTAssertEqual(afterAchievements, [.trackerAchievements])
    }

    func test_rootView_should_pushLevelsFromAchievementsLevelCard() {
        // Arrange
        router.selectTab(.tracker)
        router.trackerPath = [.trackerAchievements]
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Current streak") })

        // Act
        host.tap("pts")
        host.pump(0.4)

        // Assert
        XCTAssertEqual(router.trackerPath, [.trackerAchievements, .trackerLevels])
    }

    func test_rootView_should_pushLevelsFromTrackerSummary() {
        // Arrange
        router.selectTab(.tracker)
        let (host, _) = makeHost()

        // Act
        host.tap(", Level")

        // Assert
        XCTAssertEqual(router.trackerPath, [.trackerLevels])
    }

    // MARK: Search tab

    func test_rootView_should_searchAndPushSurahDetail() {
        // Arrange
        router.selectTab(.search)
        let (host, _) = makeHost()
        host.pump(0.3)

        // Act
        host.search("kahf")
        host.pump(until: { host.contains("110 verses") })
        host.tap("110 verses")
        host.pump(0.3)

        // Assert
        XCTAssertTrue(host.contains("Search"))
        XCTAssertEqual(
            router.searchPath,
            [.surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: nil)]
        )
    }

    func test_rootView_should_openMathuratEntryFromSearch() {
        // Arrange
        router.selectTab(.search)
        let (host, _) = makeHost()
        host.pump(0.3)
        host.search("Seeking Refuge")
        host.pump(until: { host.contains("Isti'adhah (Seeking Refuge)") })

        // Act
        host.tap("Isti'adhah (Seeking Refuge)")
        host.pump(0.5)

        // Assert
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.mathurat])
        XCTAssertTrue(router.searchPath.isEmpty)
    }

    func test_rootView_should_pushHisnChapterFromSearch() {
        // Arrange
        router.selectTab(.search)
        let (host, _) = makeHost()
        host.pump(0.3)
        host.search("waking up")
        host.pump(until: { host.contains("Upon waking up") })

        // Act
        host.tap("Upon waking up")
        host.pump(0.5)

        // Assert
        XCTAssertEqual(router.selectedTab, .search)
        XCTAssertEqual(router.searchPath, [.hisnChapter(id: 1)])
    }

    func test_rootView_should_pushBookmarkedAyahFromSearch() {
        // Arrange
        addSharedBookmark(SurahBookmark(surahNumber: 18, numberInSurah: 10))
        router.selectTab(.search)
        let (host, _) = makeHost()
        host.pump(0.3)
        host.search("kahf")
        host.pump(until: { host.contains("Verse 10") })

        // Act
        host.tap("Verse 10")
        host.pump(0.3)
        let pushed = router.searchPath
        router.searchPath = []
        host.pump(0.3)

        // Assert
        XCTAssertEqual(
            pushed,
            [.surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: 10)]
        )
        XCTAssertTrue(router.searchPath.isEmpty)
    }

    // MARK: Alerts and settings sheet

    func test_rootView_should_showErrorAlertAndClearItOnOK() {
        // Arrange
        let (host, _) = makeHost()

        // Act
        router.errorMessage = "Network unavailable"
        host.pump(0.6)
        let shown = host.contains("Network unavailable")
        host.tapAlertButton("OK")

        // Assert
        XCTAssertTrue(shown)
        XCTAssertNil(router.errorMessage)
    }

    func test_rootView_should_reportListErrorsThroughRouter() {
        for tab in [AppTab.reading, .search] {
            // Arrange
            SurahCatalog.shared.store([])
            ViewsFixtures.route(list: nil)
            router = AppRouter()
            router.selectTab(tab)
            if tab == .reading {
                router.readingPath = [.bookmarkList]
            }

            // Act
            let (host, _) = makeHost()
            host.pump(until: { self.router.errorMessage != nil })

            // Assert
            XCTAssertEqual(router.errorMessage, ViewsFixtures.serverErrorMessage, "\(tab)")
            host.tearDown()
        }
        SurahCatalog.shared.store(ViewsFixtures.loadedCatalog().surahs)
    }

    func test_settingsSheet_should_showSettingsAndCloseButton() {
        // Arrange
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)
        host.pump(until: { host.contains("Al-Kahf Reminder") })
        let shown = host.contains("Settings")

        // Act
        host.tapLast("Close")
        host.pump(0.8)

        // Assert
        XCTAssertTrue(shown)
        XCTAssertFalse(router.settingsPresented)
    }

    func test_settingsSheet_should_pushWidgetGuide() {
        // Arrange
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)
        host.pump(until: { host.contains("Widget Guide") })

        // Act
        host.tapLast("Widget Guide")
        host.pump(until: { host.contains("Choose a widget") })

        // Assert
        XCTAssertTrue(host.contains("How to Add a Widget"))
    }

    func test_settingsSheet_should_pushHomeShortcuts() {
        // Arrange
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)
        host.pump(until: { host.contains("Home Shortcuts") })

        // Act
        host.tapLast("Home Shortcuts")
        host.pump(until: { host.contains("More Features") })

        // Assert
        XCTAssertTrue(host.contains("On Home"))
        XCTAssertTrue(host.contains("Add Istiqamah Tracker"))
    }

    func test_rootView_should_showChosenHomeShortcuts() {
        // Arrange
        HomeShortcuts.save([.tracker, .tasbih])

        // Act
        let (host, _) = makeHost()
        host.pump(until: { host.contains("Tasbih") })

        // Assert
        XCTAssertTrue(host.labels().contains("Istiqamah Tracker"))
        XCTAssertFalse(host.labels().contains("Al-Mathurat"))
    }

    func test_settingsSheet_should_pushTrackerSettingsAndManageCategories() {
        // Arrange
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)
        host.pump(until: { host.contains("Tracker Settings") })

        // Act
        host.tapLast("Tracker Settings")
        host.pump(until: { host.contains("Manage Categories") })
        let trackerSettingsShown = host.contains("Reset Today's Progress")
        host.tapLast("Manage Categories")
        host.pump(0.6)

        // Assert
        XCTAssertTrue(trackerSettingsShown)
        XCTAssertTrue(host.contains("Custom Categories") || host.contains("You have no custom categories"))
    }

    func test_settingsSheet_should_resetTodayAndReturnToSettings() {
        // Arrange
        taskManager.toggleTaskCompletion(task: taskManager.tasks[0])
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)
        host.pump(until: { host.contains("Tracker Settings") })
        host.tapLast("Tracker Settings")
        host.pump(until: { host.contains("Reset Today's Progress") })

        // Act
        host.tapLast("Reset Today's Progress")
        host.pump(until: { host.contains("Are you sure you want to reset today's progress?") })
        host.tapAlertButton("Reset")
        host.pump(0.8)

        // Assert
        XCTAssertFalse(taskManager.tasks.contains(where: \.isCompleted))
        XCTAssertTrue(host.contains("Widget Guide"))
    }

    func test_settingsSheet_should_resetAllAndReturnToSettings() {
        // Arrange
        taskManager.addCustomCategory(name: "Study", icon: "book")
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)
        host.pump(until: { host.contains("Tracker Settings") })
        host.tapLast("Tracker Settings")
        host.pump(until: { host.contains("Reset All") })

        // Act
        host.tapLast("Reset All")
        host.pump(until: { host.contains("Reset all will restore everything") })
        host.tapAlertButton("Reset")
        host.pump(0.8)

        // Assert
        XCTAssertTrue(taskManager.customCategories.isEmpty)
        XCTAssertTrue(host.contains("Widget Guide"))
    }

    func test_settingsSheet_should_showEditionErrorAlert() {
        // Arrange
        ViewsFixtures.route(editions: nil)
        let (host, _) = makeHost()
        router.settingsPresented = true
        host.pump(0.8)

        // Act
        let shown = host.pump(until: { host.contains(ViewsFixtures.serverErrorMessage) })
        host.tapAlertButton("OK")
        host.pump(until: { !host.contains(ViewsFixtures.serverErrorMessage) })

        // Assert
        XCTAssertTrue(shown)
        XCTAssertFalse(host.contains(ViewsFixtures.serverErrorMessage))
        XCTAssertTrue(router.settingsPresented)
    }

    // MARK: Split view

    /// Wide enough for the sidebar to stay open, as on an iPad in landscape.
    private let wideSize = CGSize(width: 1366, height: 1366)

    func test_rootView_should_startWithSidebarHidden_when_windowIsNarrow() {
        // Arrange
        let size = CGSize(width: 900, height: 1366)

        // Act
        let (host, _) = makeHost(sizeClass: .regular, size: size)
        host.pump(0.5)

        // Assert
        XCTAssertTrue(host.contains("Assalamualaikum"))
        // A section heading, as Home's shortcuts share the feature names.
        XCTAssertFalse(host.labels().contains(SidebarSection.pray.title))
    }

    func test_rootView_should_showSurahBesideList_when_wide() {
        // Arrange
        router.openReading([.quranList])
        let (host, _) = makeHost(sizeClass: .regular, size: wideSize)
        host.pump(until: { host.contains("All Surahs") })
        let hintBefore = host.contains("Choose something to read")

        // Act
        router.push(.surahDetail(surahNumber: 1, title: "Al-Faatiha", bookmarkedAyah: nil))
        host.pump(0.8)

        // Assert
        XCTAssertTrue(hintBefore)
        XCTAssertFalse(host.contains("Choose something to read"))
        XCTAssertTrue(host.contains("All Surahs"))
        XCTAssertEqual(router.readingPath.count, 2)
    }

    func test_rootView_should_showOnlySurah_when_narrow() {
        // Arrange
        let surah = AppRoute.surahDetail(surahNumber: 1, title: "Al-Faatiha", bookmarkedAyah: nil)
        router.openReading([.quranList, surah])

        // Act
        let (host, _) = makeHost(sizeClass: .regular, size: CGSize(width: 600, height: 1366))
        host.pump(0.8)

        // Assert
        XCTAssertFalse(host.contains("All Surahs"))
        XCTAssertEqual(router.readingPath, [.quranList, surah])
    }

    func test_rootView_should_showHomeInTwoColumns_when_wide() {
        // Arrange
        let (host, _) = makeHost(sizeClass: .regular, size: wideSize)

        // Act
        host.pump(until: { host.contains("Quick Access") })
        host.pump(0.8)
        let today = host.frame(of: "Today")
        let quickAccess = host.frame(of: "Quick Access")

        // Assert
        XCTAssertEqual(today.minY, quickAccess.minY, accuracy: 1)
        XCTAssertGreaterThan(quickAccess.minX, today.maxX)
    }

    func test_rootView_should_showSidebarInRegularWidth() {
        // Arrange
        let size = wideSize
        let rows = ["Home", "Search"]
            + SidebarSection.allCases.flatMap { [$0.title] + $0.features.map(\.title) }
            + ["Settings"]

        // Act
        let (host, _) = makeHost(
            sizeClass: .regular,
            size: size
        )
        host.pump(0.5)

        // Assert
        XCTAssertTrue(host.contains("Hidayah"))
        for row in rows {
            XCTAssertTrue(host.contains(row), "Missing sidebar item \(row)")
        }
    }

    func test_rootView_should_hideHomeLogo_when_splitView() {
        // Arrange
        let size = wideSize
        let (host, _) = makeHost(sizeClass: .regular, size: size)
        host.pump(until: { host.contains("Assalamualaikum") })
        let logosOnHome = host.labels().filter { $0 == "Hidayah" }.count

        // Act
        host.selectListRow("Search")
        host.pump(0.5)
        let logosOnSearch = host.labels().filter { $0 == "Hidayah" }.count

        // Assert
        // Search has only the sidebar logo, so Home must have no extra one.
        XCTAssertGreaterThan(logosOnSearch, 0)
        XCTAssertEqual(logosOnHome, logosOnSearch)
    }

    func test_rootView_should_switchDetailFromSidebar() {
        // Arrange
        router.selectTab(.reading)
        router.readingPath = [.bookmarkList]
        let (host, _) = makeHost(
            sizeClass: .regular,
            size: wideSize
        )
        host.pump(until: { host.contains("Rakaat Counter") })

        // Act
        host.selectListRow("Tracker")
        let afterTracker = router.selectedTab
        host.selectListRow("Home")
        let afterHome = router.selectedTab
        host.selectListRow("Search")

        // Assert
        XCTAssertEqual(afterTracker, .tracker)
        XCTAssertEqual(afterHome, .home)
        XCTAssertEqual(router.selectedTab, .search)
        XCTAssertEqual(router.savedReadingPath, [.bookmarkList])
    }

    func test_rootView_should_openFeatureFromSidebar() {
        // Arrange
        let (host, _) = makeHost(
            sizeClass: .regular,
            size: wideSize
        )

        // Act
        host.selectListRow("Hisnul Muslim")

        // Assert
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.hisnulMuslim])
    }

    func test_rootView_should_switchLayoutWhenSizeClassChanges() {
        // Arrange
        // Home shows the logo in compact width too, so start on a tab that doesn't.
        router.selectTab(.reading)
        let (host, model) = makeHost(size: wideSize)
        let compactHasSidebarLogo = host.contains("Hidayah")

        // Act
        model.sizeClass = .regular
        host.pump(0.6)
        let regularHasSidebarLogo = host.contains("Hidayah")
        router.readingPath = [.bookmarkList]
        host.pump(0.4)

        // Assert
        XCTAssertFalse(compactHasSidebarLogo)
        XCTAssertTrue(regularHasSidebarLogo)
    }

    func test_rootView_should_configureTabBarIcons() {
        // Arrange
        let (host, _) = makeHost()

        // Act
        host.attachToScene()
        host.pump(0.6)
        let tabBar = host.firstView(of: UITabBar.self)

        // Assert
        XCTAssertEqual(tabBar?.items?.count, AppTab.allCases.count)
        XCTAssertNotNil(tabBar?.items?[1].image)
        XCTAssertNotNil(tabBar?.items?[1].selectedImage)
        XCTAssertNotNil(tabBar?.items?[2].image)
        XCTAssertEqual(tabBar?.items?[0].image?.renderingMode, .alwaysTemplate)
        host.tearDown()
    }

    func test_appTab_should_exposeTitlesAndIcons() {
        // Arrange
        let tabs = AppTab.allCases

        // Act
        let titles = tabs.map(\.title)
        let icons = tabs.map(\.icon)
        let selectedIcons = tabs.map(\.selectedIcon)

        // Assert
        XCTAssertEqual(titles, ["Home", "Reading", "Tracker", "Search"])
        XCTAssertEqual(icons, ["house", "book", "checklist.unchecked", "magnifyingglass"])
        XCTAssertEqual(selectedIcons, ["house.fill", "book.fill", "checklist.checked", "magnifyingglass"])
        XCTAssertEqual(tabs.map(\.id), [0, 1, 2, 3])
    }
}
