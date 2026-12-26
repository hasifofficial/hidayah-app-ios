//
//  AppRouterTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class AppRouterTests: XCTestCase {
    private var sut: AppRouter!

    private let detail = AppRoute.surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: nil)

    override func setUp() async throws {
        try await super.setUp()
        sut = AppRouter()
        // Most tests exercise the Reading stack, so start there.
        sut.selectTab(.reading)
    }

    override func tearDown() async throws {
        sut = nil
        try await super.tearDown()
    }

    func test_init_should_startOnHomeWithEmptyPaths() {
        // Arrange
        // Nothing to arrange beyond the clean state from setUp.

        // Act
        let router = AppRouter()

        // Assert
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertTrue(router.homePath.isEmpty)
        XCTAssertTrue(router.readingPath.isEmpty)
        XCTAssertTrue(router.searchPath.isEmpty)
        XCTAssertTrue(router.trackerPath.isEmpty)
        XCTAssertFalse(router.settingsPresented)
        XCTAssertNil(router.errorMessage)
    }

    func test_selectTab_should_ignoreCurrentTab() {
        // Arrange
        sut.readingPath = [detail]

        // Act
        sut.selectTab(.reading)

        // Assert
        XCTAssertEqual(sut.readingPath, [detail])
        XCTAssertTrue(sut.savedReadingPath.isEmpty)
    }

    func test_selectTab_should_saveAndClearPathOfPreviousTab() {
        // Arrange
        sut.readingPath = [detail]

        // Act
        sut.selectTab(.tracker)

        // Assert
        XCTAssertEqual(sut.selectedTab, .tracker)
        XCTAssertTrue(sut.readingPath.isEmpty)
        XCTAssertEqual(sut.savedReadingPath, [detail])
    }

    func test_selectTab_should_restoreSavedPathWhenReturning() {
        // Arrange
        sut.readingPath = [detail]
        sut.selectTab(.tracker)
        sut.trackerPath = [.trackerCalendar, .trackerDay(dayKey: "2026-03-10")]

        // Act
        sut.selectTab(.reading)

        // Assert
        XCTAssertEqual(sut.readingPath, [detail])
        XCTAssertTrue(sut.savedReadingPath.isEmpty)
        XCTAssertTrue(sut.trackerPath.isEmpty)
        XCTAssertEqual(sut.savedTrackerPath, [.trackerCalendar, .trackerDay(dayKey: "2026-03-10")])
    }

    func test_selectTab_should_restoreTrackerPath() {
        // Arrange
        sut.selectTab(.tracker)
        sut.trackerPath = [.trackerAchievements]
        sut.selectTab(.reading)

        // Act
        sut.selectTab(.tracker)

        // Assert
        XCTAssertEqual(sut.trackerPath, [.trackerAchievements])
        XCTAssertTrue(sut.savedTrackerPath.isEmpty)
    }

    func test_selectTab_should_saveAndRestoreSearchPath() {
        // Arrange
        sut.selectTab(.search)
        sut.searchPath = [detail]
        sut.selectTab(.home)
        XCTAssertTrue(sut.searchPath.isEmpty)

        // Act
        sut.selectTab(.search)

        // Assert
        XCTAssertEqual(sut.searchPath, [detail])
        XCTAssertTrue(sut.savedSearchPath.isEmpty)
    }

    func test_selectTab_should_restoreReadingPathAfterVisitingSearch() {
        // Arrange
        sut.readingPath = [.mathurat]
        sut.selectTab(.search)

        // Act
        sut.selectTab(.reading)

        // Assert
        XCTAssertEqual(sut.readingPath, [.mathurat])
        XCTAssertTrue(sut.savedReadingPath.isEmpty)
    }

    func test_openReading_should_replaceSavedReadingPath() {
        // Arrange
        sut.readingPath = [.quranList, .bookmarkList]
        sut.selectTab(.tracker)

        // Act
        sut.openReading([.quranList, detail])

        // Assert
        XCTAssertEqual(sut.selectedTab, .reading)
        XCTAssertEqual(sut.readingPath, [.quranList, detail])
        XCTAssertTrue(sut.savedReadingPath.isEmpty)
    }

    func test_openHome_should_replacePath_when_alreadyOnHome() {
        // Arrange
        sut.homePath = [.quranList, detail]

        // Act
        sut.openHome([.explore, .qibla])

        // Assert
        XCTAssertEqual(sut.selectedTab, .home)
        XCTAssertEqual(sut.homePath, [.explore, .qibla])
        XCTAssertTrue(sut.savedHomePath.isEmpty)
    }

    func test_openMathurat_should_pushMathuratAndSetFocus() {
        // Arrange
        sut.selectTab(.search)

        // Act
        sut.openMathurat(focusOrder: 7)

        // Assert
        XCTAssertEqual(sut.selectedTab, .reading)
        XCTAssertEqual(sut.readingPath, [.mathurat])
        XCTAssertEqual(sut.mathuratFocusOrder, 7)
    }

    func test_openHisnulMuslim_should_pushChapterOverList() {
        // Arrange
        sut.selectTab(.search)

        // Act
        sut.openHisnulMuslim(chapter: 5)

        // Assert
        XCTAssertEqual(sut.selectedTab, .reading)
        XCTAssertEqual(sut.readingPath, [.hisnulMuslim, .hisnChapter(id: 5)])
    }

    func test_apply_should_closeHisnScreens_when_flagTurnsItOff() {
        // Arrange
        sut.openHisnulMuslim(chapter: 5)

        // Act
        sut.apply(FeatureAvailability(disabled: [.hisn]))

        // Assert
        XCTAssertTrue(sut.readingPath.isEmpty)
        XCTAssertEqual(sut.selectedTab, .reading)
    }

    func test_selectTab_should_saveAndRestoreHomePath() {
        // Arrange
        sut.selectTab(.home)
        sut.homePath = [.mathurat]
        sut.selectTab(.tracker)
        let savedWhileAway = sut.savedHomePath

        // Act
        sut.selectTab(.home)

        // Assert
        XCTAssertEqual(savedWhileAway, [.mathurat])
        XCTAssertEqual(sut.homePath, [.mathurat])
        XCTAssertTrue(sut.savedHomePath.isEmpty)
    }

    func test_push_should_appendToSelectedTabStack() {
        // Arrange
        var pushed: [AppTab: [AppRoute]] = [:]

        // Act
        for tab in AppTab.allCases {
            sut.selectTab(tab, clearingPaths: false)
            sut.push(.bookmarkList)
        }
        pushed[.home] = sut.homePath
        pushed[.reading] = sut.readingPath
        pushed[.tracker] = sut.trackerPath
        pushed[.search] = sut.searchPath

        // Assert
        XCTAssertEqual(pushed[.home], [.bookmarkList])
        XCTAssertEqual(pushed[.reading], [.bookmarkList])
        XCTAssertEqual(pushed[.tracker], [.bookmarkList])
        XCTAssertEqual(pushed[.search], [.bookmarkList])
    }

    func test_selectTab_should_keepPathsWhenNotClearing() {
        // Arrange
        sut.readingPath = [detail]
        sut.trackerPath = [.trackerLevels]

        // Act
        sut.selectTab(.tracker, clearingPaths: false)

        // Assert
        XCTAssertEqual(sut.selectedTab, .tracker)
        XCTAssertEqual(sut.readingPath, [detail])
        XCTAssertEqual(sut.trackerPath, [.trackerLevels])
        XCTAssertTrue(sut.savedReadingPath.isEmpty)
    }

    func test_settingsRoute_should_distinguishCases() {
        // Arrange
        let routes: Set<SettingsRoute> = [.trackerSettings, .manageCategories, .widgetGuide]

        // Act
        let count = routes.count

        // Assert
        XCTAssertEqual(count, 3)
    }

    // MARK: Feature flags

    func test_apply_should_closeScreensOfDisabledFeature() {
        // Arrange
        sut.selectTab(.home)
        sut.homePath = [.explore, .qadaFasting]
        sut.savedReadingPath = [.quranList]

        // Act
        sut.apply(FeatureAvailability(disabled: [.qada]))

        // Assert
        XCTAssertEqual(sut.homePath, [.explore])
        XCTAssertEqual(sut.savedReadingPath, [.quranList])
    }

    func test_apply_should_leaveHiddenTabForHome() {
        // Arrange
        sut.selectTab(.tracker)
        sut.trackerPath = [.trackerCalendar]

        // Act
        sut.apply(FeatureAvailability(disabled: [.tracker]))

        // Assert
        XCTAssertEqual(sut.selectedTab, .home)
        XCTAssertTrue(sut.trackerPath.isEmpty)
        XCTAssertTrue(sut.savedTrackerPath.isEmpty)
    }

    func test_open_should_doNothing_when_featureDisabled() {
        // Arrange
        sut.selectTab(.home)
        sut.apply(FeatureAvailability(disabled: [.qibla, .tracker]))

        // Act
        sut.open(.qibla)
        sut.open(.tracker)

        // Assert
        XCTAssertEqual(sut.selectedTab, .home)
        XCTAssertTrue(sut.homePath.isEmpty)
    }


    // MARK: Sidebar

    func test_sidebarItem_should_followOpenScreen() {
        // Arrange
        let cases: [(AppTab, [AppRoute], SidebarItem?)] = [
            (.home, [], .home),
            (.home, [.explore], .home),
            (.home, [detail], .home),
            (.home, [.explore, .qibla], .feature(.qibla)),
            (.home, [.quranList, detail], .feature(.quran)),
            (.reading, [], nil),
            (.reading, [.hisnulMuslim, .hisnChapter(id: 3)], .feature(.hisn)),
            (.tracker, [.trackerCalendar], .feature(.tracker)),
            (.search, [detail], .search)
        ]

        // Act
        let items = cases.map { tab, path, _ in
            sut.selectTab(tab)
            sut.currentPath = path
            return sut.sidebarItem
        }

        // Assert
        XCTAssertEqual(items, cases.map(\.2))
    }

    func test_openSidebarItem_should_openEveryFeature() {
        // Arrange
        let features = SidebarSection.allCases.flatMap(\.features)

        // Act
        let opened = features.map { feature in
            sut.open(SidebarItem.feature(feature))
            return sut.sidebarItem
        }

        // Assert
        XCTAssertEqual(Set(features), Set(AppFeature.allCases))
        XCTAssertEqual(opened, features.map { .feature($0) })
    }

    func test_openSidebarItem_should_returnToWhereFeatureWasLeft() {
        // Arrange
        sut.readingPath = [.quranList, detail]

        // Act
        sut.open(SidebarItem.feature(.mathurat))
        let mathuratPath = sut.readingPath
        sut.open(SidebarItem.feature(.quran))

        // Assert
        XCTAssertEqual(mathuratPath, [.mathurat])
        XCTAssertEqual(sut.readingPath, [.quranList, detail])
    }

    func test_openSidebarHome_should_leaveFeatureOpenedFromHome() {
        // Arrange
        sut.openHome([.explore, .qibla])

        // Act
        sut.open(SidebarItem.home)

        // Assert
        XCTAssertEqual(sut.selectedTab, .home)
        XCTAssertTrue(sut.homePath.isEmpty)
    }

    func test_openSidebarItem_should_ignoreFeatureTurnedOff() {
        // Arrange
        sut.selectTab(.home)
        sut.apply(FeatureAvailability(disabled: [.tasbih]))

        // Act
        sut.open(SidebarItem.feature(.tasbih))

        // Assert
        XCTAssertEqual(sut.sidebarItem, .home)
    }
}
