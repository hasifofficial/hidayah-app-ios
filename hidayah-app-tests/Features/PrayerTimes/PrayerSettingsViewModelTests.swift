//
//  PrayerSettingsViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class PrayerSettingsViewModelTests: XCTestCase {
    private var harness: PrayerHarness!

    override func setUp() async throws {
        try await super.setUp()
        resetStorage()
        harness = PrayerHarness()
    }

    override func tearDown() async throws {
        harness = nil
        resetStorage()
        try await super.tearDown()
    }

    private func makeSUT(allowed: Bool = true) -> PrayerSettingsViewModel {
        PrayerSettingsViewModel(
            manager: harness.manager,
            notificationsAllowed: { allowed },
            searchDelay: .zero
        )
    }

    private func item(_ value: String) -> ItemSelector {
        ItemSelector(title: "", value: value, item: nil)
    }

    func test_values_should_describeTheDefaults() {
        // Arrange & Act
        let sut = makeSUT()

        // Assert
        XCTAssertEqual(sut.placeValue, "Not set")
        XCTAssertEqual(sut.methodValue, "Automatic")
        XCTAssertEqual(sut.notificationsValue, "On")
        XCTAssertEqual(sut.reminderValue, "Off")
    }

    func test_select_should_saveEachChoice() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.select(item("17"), for: .method)
        sut.select(item("1"), for: .asr)
        sut.select(item("2"), for: .highLatitude)
        sut.select(item("10"), for: .reminder)

        // Assert
        XCTAssertEqual(harness.manager.settings.methodID, 17)
        XCTAssertEqual(harness.manager.settings.asrMethod, .hanafi)
        XCTAssertEqual(harness.manager.settings.highLatitudeRule, .seventhOfNight)
        XCTAssertEqual(sut.reminderValue, "10 minutes before")
        XCTAssertEqual(sut.methodValue, "Jabatan Kemajuan Islam Malaysia (JAKIM)")
    }

    func test_select_should_goBackToAutomatic() {
        // Arrange
        let sut = makeSUT()
        sut.select(item("17"), for: .method)

        // Act
        sut.select(item(""), for: .method)

        // Assert
        XCTAssertNil(harness.manager.settings.methodID)
        XCTAssertEqual(sut.selectedValue(for: .method), "")
    }

    func test_zone_should_onlyShowInMalaysiaAndBeSelectable() async {
        // Arrange
        let sut = makeSUT()
        let before = sut.zoneValue
        _ = await harness.makeReadyManager()

        // Act
        let automatic = sut.zoneValue
        sut.select(item("SGR01"), for: .zone)

        // Assert
        XCTAssertNil(before)
        XCTAssertEqual(automatic, "Automatic (WLY01)")
        XCTAssertEqual(sut.zoneValue, "SGR01")
        XCTAssertEqual(sut.items(for: .zone).count, JakimZoneList.bundled.zones.count + 1)
    }

    func test_city_should_onlyShowInIndonesiaAndBeSelectable() async {
        // Arrange
        let sut = makeSUT()
        let before = sut.cityValue
        await harness.manager.usePlace(PrayerFixtures.jakarta)

        // Act
        let automatic = sut.cityValue
        sut.select(item("jawa-barat/kota-bandung"), for: .city)

        // Assert
        XCTAssertNil(before)
        XCTAssertEqual(automatic, "Automatic (Kota Jakarta)")
        XCTAssertEqual(sut.cityValue, "Kota Bandung")
        XCTAssertEqual(sut.items(for: .city).count, KemenagCity.all.count + 1)
        XCTAssertNil(sut.zoneValue)
    }

    func test_searchPrompt_should_onlyBeSet_forTheCityList() {
        // Arrange
        let selections: [PrayerSettingsViewModel.Selection] = [.method, .zone, .city, .asr]

        // Act
        let searchable = selections.filter { $0.searchPrompt != nil }

        // Assert
        XCTAssertEqual(searchable, [.city])
    }

    func test_items_should_includeTheSelectedValue() {
        // Arrange
        let sut = makeSUT()
        let selections: [PrayerSettingsViewModel.Selection] = [
            .method, .zone, .city, .asr, .highLatitude, .reminder, .tone
        ]

        // Act
        let missing = selections.filter { selection in
            !sut.items(for: selection).contains { $0.value == sut.selectedValue(for: selection) }
        }

        // Assert
        XCTAssertEqual(missing, [])
        XCTAssertFalse(selections.contains { $0.title.hasPrefix("prayer_") })
    }

    func test_notificationsValue_should_countPrayers() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.setNotifies(false, for: .fajr)

        // Assert
        XCTAssertEqual(sut.notificationsValue, "4 of 5")
    }

    func test_messagePreview_should_followTheTone() async {
        // Arrange
        _ = await harness.makeReadyManager()
        let sut = makeSUT()

        // Act
        sut.select(item("gentle"), for: .tone)
        let preview = sut.messagePreview(now: harness.clock.now)

        // Assert
        XCTAssertEqual(sut.toneValue, "Gentle")
        XCTAssertTrue(preview.title.hasPrefix("Dhuhr · "), preview.title)
        XCTAssertEqual(preview.body, "Set the day down for a while. It’s time for Dhuhr.")
    }

    func test_selectAzan_should_previewRecordings() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.selectAzan(.mishary1)
        let selected = sut.azanSound
        let previewing = sut.previewingSound
        sut.selectAzan(.silent)

        // Assert
        XCTAssertEqual(selected, .mishary1)
        XCTAssertEqual(previewing, .mishary1)
        XCTAssertEqual(sut.azanSound, .silent)
        XCTAssertNil(sut.previewingSound)
    }

    func test_checkNotificationAccess_should_reportDenied() async {
        // Arrange
        let sut = makeSUT(allowed: false)

        // Act
        await sut.checkNotificationAccess()

        // Assert
        XCTAssertFalse(sut.isNotificationAllowed)
    }

    func test_search_should_showResults() async {
        // Arrange
        harness.locator.searchResult = .success([PrayerFixtures.london])
        let sut = makeSUT()

        // Act
        sut.search("London")
        await waitUntil { sut.searchState != .searching }

        // Assert
        XCTAssertEqual(sut.searchState, .results([PrayerFixtures.london]))
    }

    func test_search_should_stayIdle_when_textIsShort() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.search(" L ")

        // Assert
        XCTAssertEqual(sut.searchState, .idle)
    }

    func test_search_should_reportFailure() async {
        // Arrange
        harness.locator.searchResult = .failure(PrayerLocationError.unavailable)
        let sut = makeSUT()

        // Act
        sut.search("London")
        await waitUntil { sut.searchState != .searching }

        // Assert
        XCTAssertEqual(sut.searchState, .failed)
    }

    func test_setShown_should_hideFromEverySettingsList() {
        // Arrange
        let sut = makeSUT()

        // Act
        sut.setShown(false, for: .dhuha)

        // Assert
        XCTAssertFalse(sut.isShown(.dhuha))
        XCTAssertFalse(sut.visiblePrayers.contains(.dhuha))
        XCTAssertEqual(sut.visibleSunnah, [.israk])
    }

    func test_resetAdjustments_should_clearEveryTime() {
        // Arrange
        let sut = makeSUT()
        sut.setAdjustment(2, for: .fajr)

        // Act
        sut.resetAdjustments()

        // Assert
        XCTAssertFalse(sut.hasAdjustments)
        XCTAssertEqual(sut.adjustment(for: .fajr), 0)
    }
}
