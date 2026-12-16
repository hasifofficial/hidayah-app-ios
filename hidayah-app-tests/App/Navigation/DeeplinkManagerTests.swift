//
//  DeeplinkManagerTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class DeeplinkManagerTests: XCTestCase {
    private var router: AppRouter!
    private var sut: DeeplinkManager!

    override func setUp() async throws {
        try await super.setUp()
        router = AppRouter()
        sut = DeeplinkManager(router: router)
    }

    override func tearDown() async throws {
        router = nil
        sut = nil
        try await super.tearDown()
    }

    private func handle(_ string: String) -> Bool {
        sut.handleDeepLink(url: URL(string: string)!)
    }

    func test_handleDeepLink_should_openQuranTab() {
        // Arrange
        router.selectTab(.tracker)
        router.settingsPresented = true

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/quran")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.quranList])
        XCTAssertFalse(router.settingsPresented)
    }

    func test_handleDeepLink_should_openSurahDetail() {
        // Arrange
        router.selectTab(.tracker)

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/quran/18")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(
            router.readingPath,
            [.quranList, .surahDetail(surahNumber: 18, title: nil, bookmarkedAyah: nil)]
        )
    }

    func test_handleDeepLink_should_openSurahDetailAtAyah() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/quran/2/255"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(
            router.readingPath,
            [.quranList, .surahDetail(surahNumber: 2, title: nil, bookmarkedAyah: 255)]
        )
    }

    func test_handleDeepLink_should_ignoreNonNumericAyah() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/quran/2/abc"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(
            router.readingPath,
            [.quranList, .surahDetail(surahNumber: 2, title: nil, bookmarkedAyah: nil)]
        )
    }

    func test_handleDeepLink_should_treatNonNumericSurahAsQuranTab() {
        // Arrange
        router.readingPath = [.bookmarkList]

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/quran/kahf")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.quranList])
    }

    func test_handleDeepLink_should_openBookmarkList() {
        // Arrange
        router.selectTab(.search)

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/bookmark")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.quranList, .bookmarkList])
    }

    func test_handleDeepLink_should_openTrackerTab() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/tracker"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .tracker)
    }

    func test_handleDeepLink_should_openMathuratTab() {
        // Arrange
        router.settingsPresented = true

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/mathurat")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.mathurat])
        XCTAssertNil(router.mathuratFocusOrder)
        XCTAssertFalse(router.settingsPresented)
    }

    func test_handleDeepLink_should_focusMathuratEntry() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/mathurat/13"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.mathurat])
        XCTAssertEqual(router.mathuratFocusOrder, 13)
        XCTAssertEqual(router.mathuratFocusEdition, .sughra)
    }

    func test_handleDeepLink_should_focusKubraEntry() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/mathurat/kubra/21"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.readingPath, [.mathurat])
        XCTAssertEqual(router.mathuratFocusEdition, .kubra)
        XCTAssertEqual(router.mathuratFocusOrder, 21)
    }

    func test_handleDeepLink_should_keepEdition_when_noEntryGiven() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/mathurat"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertNil(router.mathuratFocusEdition)
    }

    func test_handleDeepLink_should_ignoreNonNumericMathuratOrder() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/mathurat/abc"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.mathurat])
        XCTAssertNil(router.mathuratFocusOrder)
    }

    func test_handleDeepLink_should_openHisnulMuslim() {
        // Arrange
        router.selectTab(.tracker)
        router.settingsPresented = true

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/hisn")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .reading)
        XCTAssertEqual(router.readingPath, [.hisnulMuslim])
        XCTAssertFalse(router.settingsPresented)
    }

    func test_handleDeepLink_should_openHisnChapter() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/hisn/27"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.readingPath, [.hisnulMuslim, .hisnChapter(id: 27)])
    }

    func test_handleDeepLink_should_ignoreNonNumericHisnChapter() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/hisn/abc"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.readingPath, [.hisnulMuslim])
    }

    func test_handleDeepLink_should_ignoreHisn_when_flagTurnsItOff() {
        // Arrange
        router.apply(FeatureAvailability(disabled: [.hisn]))

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/hisn/3")

        // Assert
        XCTAssertFalse(handled)
        XCTAssertTrue(router.readingPath.isEmpty)
    }

    func test_handleDeepLink_should_openQiblaFromExplore() {
        // Arrange
        router.selectTab(.tracker)
        router.homePath = []
        router.savedHomePath = [.quranList]
        router.settingsPresented = true

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/qibla")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.homePath, [.explore, .qibla])
        XCTAssertTrue(router.savedHomePath.isEmpty)
        XCTAssertFalse(router.settingsPresented)
    }

    func test_handleDeepLink_should_openQadaFastingFromExplore() {
        // Arrange
        router.selectTab(.tracker)
        router.settingsPresented = true

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/qada")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.homePath, [.explore, .qadaFasting])
        XCTAssertFalse(router.settingsPresented)
    }

    func test_handleDeepLink_should_rejectUnknownHost() {
        // Arrange
        router.settingsPresented = true

        // Act
        let handled = handle("https://www.hasifofficial.com/quran")

        // Assert
        XCTAssertFalse(handled)
        XCTAssertTrue(router.settingsPresented)
        XCTAssertEqual(router.selectedTab, .home)
    }

    func test_handleDeepLink_should_rejectMissingPath() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertFalse(handled)
    }

    func test_handleDeepLink_should_rejectUnknownPath() {
        // Arrange
        let url = "hidayahapp://inAppDeeplink/settings"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertFalse(handled)
    }

    func test_handleDeepLink_should_rejectURLWithoutHost() {
        // Arrange
        let url = "hidayahapp:quran"

        // Act
        let handled = handle(url)

        // Assert
        XCTAssertFalse(handled)
    }

    func test_handleDeepLink_should_ignoreLink_when_featureDisabled() {
        // Arrange
        router.apply(FeatureAvailability(disabled: [.quran]))
        router.settingsPresented = true

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/quran/18")

        // Assert
        XCTAssertFalse(handled)
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertTrue(router.readingPath.isEmpty)
        XCTAssertTrue(router.settingsPresented)
    }

    func test_handleDeepLink_should_openOtherFeatures_when_oneDisabled() {
        // Arrange
        router.apply(FeatureAvailability(disabled: [.quran]))

        // Act
        let handled = handle("hidayahapp://inAppDeeplink/qada")

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.homePath, [.explore, .qadaFasting])
    }

    func test_handleDeepLink_should_openPrayerTimesOnHome() {
        // Arrange
        let router = AppRouter()
        let sut = DeeplinkManager(router: router)
        let url = URL(string: "hidayahapp://inAppDeeplink/prayer")!

        // Act
        let handled = sut.handleDeepLink(url: url)

        // Assert
        XCTAssertTrue(handled)
        XCTAssertEqual(router.homePath, [.prayerTimes])
    }

    func test_handleDeepLink_should_ignorePrayer_when_turnedOff() {
        // Arrange
        let router = AppRouter()
        router.apply(FeatureAvailability(disabled: [.prayer]))
        let sut = DeeplinkManager(router: router)
        let url = URL(string: "hidayahapp://inAppDeeplink/prayer")!

        // Act
        let handled = sut.handleDeepLink(url: url)

        // Assert
        XCTAssertFalse(handled)
        XCTAssertEqual(router.homePath, [])
    }
}
