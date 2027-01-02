//
//  PrayerTimesManagerTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class PrayerTimesManagerTests: XCTestCase {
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

    private var savedSchedule: PrayerSchedule? {
        Storage.loadObject(key: .prayerSchedule)
    }

    // MARK: - Setting up

    func test_refresh_should_downloadNothing_when_noPlaceIsSet() async {
        // Arrange
        let sut = harness.manager

        // Act
        await sut.refresh()

        // Assert
        XCTAssertTrue(harness.service.queries.isEmpty)
        XCTAssertTrue(harness.locator.permissionRequests.isEmpty)
        XCTAssertNil(sut.schedule)
    }

    func test_useCurrentLocation_should_askForAccessAndDownload() async {
        // Arrange
        let sut = harness.manager

        // Act
        await sut.useCurrentLocation()

        // Assert
        XCTAssertEqual(harness.locator.permissionRequests, [true])
        XCTAssertEqual(sut.settings.placeMode, .automatic)
        XCTAssertEqual(sut.schedule?.placeName, "Kuala Lumpur")
        XCTAssertEqual(sut.methodName, "Jabatan Kemajuan Islam Malaysia (JAKIM)")
        XCTAssertNil(sut.problem)
    }

    func test_useCurrentLocation_should_reportDenied() async {
        // Arrange
        harness.locator.place = .failure(PrayerLocationError.denied)
        let sut = harness.manager

        // Act
        await sut.useCurrentLocation()

        // Assert
        XCTAssertEqual(sut.problem, .locationDenied)
        XCTAssertFalse(sut.hasPlace)
        XCTAssertTrue(harness.service.queries.isEmpty)
    }

    func test_usePlace_should_shareScheduleWithWidgetAndNotifications() async {
        // Arrange & Act
        let sut = await harness.makeReadyManager()

        // Assert
        XCTAssertEqual(savedSchedule, sut.schedule)
        XCTAssertEqual(harness.widgetReloads, 1)
        XCTAssertEqual(harness.center.pending.count, PrayerNotificationScheduler.limit)
    }

    // MARK: - Refreshing

    func test_refresh_should_useTheSavedTimetable_when_stillGood() async {
        // Arrange
        _ = await harness.makeReadyManager()
        let relaunched = harness.makeManager()

        // Act
        await relaunched.refresh()

        // Assert
        XCTAssertEqual(harness.service.queries.count, 1)
        XCTAssertNotNil(relaunched.schedule?.day(at: harness.clock.now))
    }

    func test_refresh_should_downloadAgain_when_fewDaysAreLeft() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        harness.clock.now = PrayerFixtures.date(20, 10)

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(harness.service.queries.map(\.fromDate), ["01-12-2026", "19-12-2026"])
    }

    func test_refresh_should_keepTheTimes_when_downloadFails() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        harness.clock.now = PrayerFixtures.date(20, 10)
        harness.service.result = .failure(RequestError.noResponse)

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.problem, .downloadFailed)
        XCTAssertNotNil(sut.schedule?.day(at: harness.clock.now))
    }

    func test_refresh_should_reportNoTimes_when_todayHasNone() async {
        // Arrange
        harness.service.result = .success(PrayerFixtures.response(days: 10...12))
        let sut = harness.manager

        // Act
        await sut.usePlace(PrayerFixtures.place)

        // Assert
        XCTAssertEqual(sut.problem, .noTimes)
    }

    func test_refresh_should_followTheDevice_when_itMovedFar() async {
        // Arrange
        let sut = harness.manager
        await sut.useCurrentLocation()
        harness.locator.place = .success(PrayerFixtures.london)

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.settings.place, PrayerFixtures.london)
        XCTAssertEqual(harness.service.queries.count, 2)
        XCTAssertEqual(harness.locator.permissionRequests, [true, false])
    }

    func test_refresh_should_keepThePlace_when_deviceBarelyMoved() async {
        // Arrange
        let sut = harness.manager
        await sut.useCurrentLocation()
        harness.locator.place = .success(
            PrayerPlace(name: "Nearby", latitude: 3.16, longitude: 101.69, timeZoneID: "Asia/Kuala_Lumpur")
        )

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.settings.place, PrayerFixtures.place)
        XCTAssertEqual(harness.service.queries.count, 1)
    }

    func test_refresh_should_notLocate_when_placeIsManual() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        await sut.refresh()

        // Assert
        XCTAssertTrue(harness.locator.permissionRequests.isEmpty)
    }

    // MARK: - e-Solat

    func test_usePlace_should_showOfficialTimes_when_inMalaysia() async {
        // Arrange
        harness.eSolat.isOnline = true

        // Act
        let sut = await harness.makeReadyManager()

        // Assert
        XCTAssertEqual(harness.eSolat.requests.first?.zone, "WLY01")
        XCTAssertEqual(sut.source, .eSolat)
        XCTAssertEqual(sut.timetableZone, "WLY01")
        XCTAssertEqual(sut.schedule?.locationName, "Kuala Lumpur, Putrajaya")
        XCTAssertEqual(
            sut.schedule?.window(from: harness.clock.now, days: 2).locationName,
            "Kuala Lumpur, Putrajaya"
        )
        // Notifications keep the short name.
        XCTAssertEqual(sut.schedule?.placeName, "Kuala Lumpur")
        XCTAssertEqual(sut.schedule?.day("2026-12-02")?.maghrib, PrayerFixtures.date(2, 19, 3))
        XCTAssertEqual(sut.schedule?.day("2026-12-02")?.time(.dhuha), PrayerFixtures.date(2, 7, 28))
    }

    func test_usePlace_should_notAskESolat_when_abroad() async {
        // Arrange
        harness.eSolat.isOnline = true

        // Act
        await harness.manager.usePlace(PrayerFixtures.london)

        // Assert
        XCTAssertTrue(harness.eSolat.requests.isEmpty)
        XCTAssertNil(harness.manager.jakimZone)
        XCTAssertEqual(harness.manager.source, .aladhan)
        XCTAssertEqual(harness.manager.schedule?.locationName, "London")
    }

    // MARK: - MUIS and Kemenag

    func test_usePlace_should_showMUISsTimes_when_inSingapore() async {
        // Arrange
        harness.hosted.isOnline = true
        let sut = harness.manager

        // Act
        await sut.usePlace(PrayerFixtures.singapore)

        // Assert
        XCTAssertEqual(harness.hosted.requests.first?.timetable, .singapore)
        XCTAssertEqual(sut.source, .muis)
        XCTAssertNil(sut.kemenagCity)
        XCTAssertEqual(sut.schedule?.locationName, "Singapore")
        XCTAssertEqual(sut.schedule?.day("2026-12-02")?.maghrib, PrayerFixtures.date(2, 19, 10))
    }

    func test_usePlace_should_showTheNearestKemenagCitysTimes_when_inIndonesia() async {
        // Arrange
        harness.hosted.isOnline = true
        let sut = harness.manager

        // Act
        await sut.usePlace(PrayerFixtures.jakarta)

        // Assert
        XCTAssertEqual(sut.kemenagCity?.id, "dki-jakarta/kota-jakarta")
        XCTAssertEqual(harness.hosted.requests.first?.timetable, .indonesia(city: "dki-jakarta/kota-jakarta"))
        XCTAssertEqual(sut.source, .kemenag)
        XCTAssertEqual(sut.schedule?.locationName, "Kota Jakarta")
        // Notifications keep the short name.
        XCTAssertEqual(sut.schedule?.placeName, "Jakarta")
    }

    func test_update_should_downloadTheChosenKemenagCity() async {
        // Arrange
        harness.hosted.isOnline = true
        let sut = harness.manager
        await sut.usePlace(PrayerFixtures.jakarta)

        // Act
        sut.update { $0.kemenagCity = "jawa-barat/kota-bandung" }
        await waitUntil { sut.schedule?.locationName == "Kota Bandung" }

        // Assert
        XCTAssertEqual(harness.hosted.requests.last?.timetable, .indonesia(city: "jawa-barat/kota-bandung"))
        XCTAssertEqual(sut.kemenagCity?.id, "jawa-barat/kota-bandung")
    }

    func test_usePlace_should_goBackToTheAutomaticKemenagCity() async {
        // Arrange
        let sut = harness.manager
        sut.update { $0.kemenagCity = "jawa-barat/kota-bandung" }

        // Act
        await sut.usePlace(PrayerFixtures.jakarta)

        // Assert
        XCTAssertNil(sut.settings.kemenagCity)
        XCTAssertEqual(sut.kemenagCity?.id, "dki-jakarta/kota-jakarta")
    }

    func test_update_should_useAladhan_when_anotherMethodIsChosen() async {
        // Arrange
        harness.eSolat.isOnline = true
        let sut = await harness.makeReadyManager()

        // Act
        sut.update { $0.methodID = 3 }
        await waitUntil { sut.source == .aladhan }

        // Assert
        XCTAssertNil(sut.jakimZone)
        XCTAssertNil(sut.timetableZone)
    }

    func test_update_should_downloadTheChosenZone() async {
        // Arrange
        harness.eSolat.isOnline = true
        let sut = await harness.makeReadyManager()

        // Act
        sut.update { $0.jakimZone = "SGR01" }
        await waitUntil { sut.timetableZone == "SGR01" }

        // Assert
        XCTAssertEqual(harness.eSolat.requests.last?.zone, "SGR01")
    }

    func test_init_should_dropTimesSavedForAReassignedZone() {
        // Arrange
        saveTimetable(zone: "SWK08", list: nil)

        // Act
        let sut = harness.makeManager()

        // Assert
        XCTAssertNil(sut.schedule)
        XCTAssertNil(savedSchedule)
    }

    func test_init_should_keepTimes_when_theZoneStillMeansTheSame() {
        // Arrange & Act
        saveTimetable(zone: "WLY01", list: nil)
        let unchanged = harness.makeManager().schedule
        saveTimetable(zone: "SWK08", list: 2)
        let current = harness.makeManager().schedule

        // Assert
        XCTAssertNotNil(unchanged)
        XCTAssertNotNil(current)
    }

    func test_refresh_should_downloadTheNewZone_when_updatingFromTheOldList() async {
        // Arrange
        harness.eSolat.isOnline = true
        let kuching = PrayerPlace(
            name: "Kuching", latitude: 1.55, longitude: 110.35, timeZoneID: "Asia/Kuching"
        )
        var settings = PrayerSettings()
        settings.placeMode = .manual
        settings.place = kuching
        Storage.save(.prayerSettings, try! JSONEncoder().encode(settings))
        saveTimetable(zone: "SWK08", list: nil)
        let sut = harness.makeManager()

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(harness.eSolat.requests.first?.zone, "SWK12")
        XCTAssertEqual(sut.timetableZone, "SWK12")
    }

    func test_update_should_rememberWhichListAZoneIsFrom() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        sut.update { $0.jakimZone = "SWK08" }
        let relaunched = harness.makeManager()

        // Assert
        XCTAssertEqual(relaunched.settings.jakimZone, "SWK08")
    }

    func test_refresh_should_followTheServersZones_when_codesChange() async {
        // Arrange
        harness.eSolat.isOnline = true
        let sut = await harness.makeReadyManager()
        sut.update { $0.jakimZone = "WLY01" }
        harness.hosted.zones = .fixture(version: 3, replacements: ["2": ["WLY01": ["WLY09"]]])
        harness.clock.now += PrayerTimesManager.zonesAge

        // Act
        await sut.refresh()
        let relaunched = harness.makeManager()

        // Assert
        XCTAssertEqual(sut.settings.jakimZone, "WLY09")
        XCTAssertEqual(harness.eSolat.requests.last?.zone, "WLY09")
        XCTAssertEqual(sut.schedule?.locationName, "New Zone")
        XCTAssertEqual(relaunched.zones, harness.hosted.zones)
        XCTAssertEqual(relaunched.settings.jakimZone, "WLY09")
    }

    func test_refresh_should_showARenamedZone_withoutDownloadingTimes() async {
        // Arrange
        harness.eSolat.isOnline = true
        let sut = await harness.makeReadyManager()
        let requests = harness.eSolat.requests.count
        harness.hosted.zones = .fixture()
        harness.clock.now += PrayerTimesManager.zonesAge

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(sut.schedule?.locationName, "Renamed")
        XCTAssertEqual(savedSchedule?.locationName, "Renamed")
        XCTAssertEqual(harness.eSolat.requests.count, requests)
    }

    func test_refresh_should_askForZonesOnlyNowAndThen_andOnlyInMalaysia() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        await sut.refresh()
        let inMalaysia = harness.hosted.zoneRequests
        harness.clock.now += PrayerTimesManager.zonesAge
        await sut.usePlace(PrayerFixtures.london)

        // Assert
        XCTAssertEqual(inMalaysia, 1)
        XCTAssertEqual(harness.hosted.zoneRequests, 1)
    }

    private func saveTimetable(zone: String, list: Int?) {
        let timetable = PrayerTimetable(
            basis: .init(
                latitude: 1.55,
                longitude: 110.35,
                timeZoneID: "Asia/Kuching",
                methodID: nil,
                asrMethod: .standard,
                highLatitudeRule: .angleBased,
                jakimZone: zone,
                jakimZoneList: list
            ),
            placeName: "Kuching",
            methodName: nil,
            days: (1...20).map(PrayerFixtures.day),
            downloadedAt: harness.clock.now,
            source: .eSolat
        )
        Storage.save(.prayerTimetable, try! JSONEncoder().encode(timetable))
    }

    func test_usePlace_should_goBackToTheAutomaticZone() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        sut.update { $0.jakimZone = "SBH06" }

        // Act
        await sut.usePlace(PrayerFixtures.place)

        // Assert
        XCTAssertEqual(sut.jakimZone?.id, "WLY01")
    }

    func test_refresh_should_askESolatAgain_when_aladhanStoodIn() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        let stoodIn = sut.source
        harness.eSolat.isOnline = true
        harness.clock.now = PrayerFixtures.date(2, 12)

        // Act
        await sut.refresh()

        // Assert
        XCTAssertEqual(stoodIn, .aladhan)
        XCTAssertEqual(sut.source, .eSolat)
    }

    // MARK: - Settings

    func test_update_should_downloadAgain_when_methodChanges() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        sut.update { $0.methodID = 3 }
        await waitUntil { self.harness.service.queries.count == 2 }

        // Assert
        XCTAssertEqual(harness.service.queries.last?.basis.methodID, 3)
    }

    func test_update_should_moveTimesWithoutDownloading_when_adjusting() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        sut.update { $0.setAdjustment(5, for: .dhuhr) }

        // Assert
        XCTAssertEqual(sut.schedule?.day("2026-12-02")?.dhuhr, PrayerFixtures.date(2, 13, 7))
        XCTAssertEqual(savedSchedule, sut.schedule)
        XCTAssertEqual(harness.service.queries.count, 1)
    }

    func test_update_should_shareHiddenTimes() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        sut.update { $0.setHidden(true, for: .israk) }

        // Assert
        let visible: [Prayer] = [.fajr, .sunrise, .dhuha, .dhuhr, .asr, .maghrib, .isha]
        XCTAssertEqual(savedSchedule?.visiblePrayers, visible)
        let watch = sut.schedule?.window(from: harness.clock.now, days: 3)
        XCTAssertEqual(watch?.visiblePrayers, visible)
        XCTAssertEqual(sut.schedule?.current(at: PrayerFixtures.date(2, 7, 20))?.prayer, .israk)
        XCTAssertEqual(harness.service.queries.count, 1)
    }

    func test_update_should_surviveRelaunch() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        sut.update { $0.azanSound = .silent }

        // Act
        let relaunched = harness.makeManager()

        // Assert
        XCTAssertEqual(relaunched.settings, sut.settings)
        XCTAssertEqual(relaunched.schedule, sut.schedule)
    }

    // MARK: - Feature flag

    func test_setEnabled_should_clearWhatIsShared_when_turnedOff() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        sut.setEnabled(false)
        await harness.scheduler.syncTask?.value

        // Assert
        XCTAssertNil(savedSchedule)
        XCTAssertTrue(harness.center.pending.isEmpty)
        XCTAssertTrue(sut.hasPlace, "The settings are kept")
    }

    func test_setEnabled_should_shareAgain_when_turnedBackOn() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        sut.setEnabled(false)

        // Act
        sut.setEnabled(true)
        await harness.scheduler.syncTask?.value

        // Assert
        XCTAssertEqual(savedSchedule, sut.schedule)
        XCTAssertFalse(harness.center.pending.isEmpty)
    }

    func test_latestPrayer_should_needTimesForTheDayAndTheFeatureOn() async {
        // Arrange
        let sut = await harness.makeReadyManager()

        // Act
        let now = sut.latestPrayer(at: PrayerFixtures.date(2, 14))
        let betweenPrayers = sut.latestPrayer(at: PrayerFixtures.date(2, 10))
        let afterMidnight = sut.latestPrayer(at: PrayerFixtures.date(2, 1))
        let expired = sut.latestPrayer(at: PrayerFixtures.date(2, 14, month: 3))
        sut.setEnabled(false)

        // Assert
        XCTAssertEqual(now?.prayer, .dhuhr)
        XCTAssertEqual(betweenPrayers?.prayer, .fajr)
        XCTAssertEqual(afterMidnight?.prayer, .isha)
        XCTAssertNil(expired)
        XCTAssertNil(sut.latestPrayer(at: PrayerFixtures.date(2, 14)))
    }

    // MARK: - Watch

    func test_watchPrayerState_should_followTheManager() async {
        // Arrange
        let sut = await harness.makeReadyManager()
        let sync = WatchSyncService(session: nil, now: { self.harness.clock.now })

        // Act
        sync.start(prayerManager: sut)
        let on = sync.makePrayerState()
        sut.setEnabled(false)
        let off = sync.makePrayerState()

        // Assert
        XCTAssertEqual(on?.schedule?.days.count, WatchPrayerState.days)
        XCTAssertEqual(on?.schedule?.days.first?.dayKey, "2026-12-01")
        XCTAssertNil(off)
    }

    func test_watchMessage_should_roundTripPrayerState() throws {
        // Arrange
        let state = WatchPrayerState(schedule: PrayerFixtures.schedule(days: 1...3))

        // Act
        let payload = try XCTUnwrap(WatchMessage.payload(for: state))

        // Assert
        XCTAssertEqual(WatchMessage.prayerState(from: payload), state)
        XCTAssertNil(WatchMessage.prayerState(from: [:]))
    }

    // MARK: - Countdown

    func test_clock_should_countHoursMinutesAndSeconds() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let texts = [-5, 0, 0.4, 9, 61, 3_600, 21_133].map {
            PrayerCountdown.clock(from: now, to: now.addingTimeInterval($0))
        }

        // Assert
        XCTAssertEqual(texts, [
            "00:00:00", "00:00:00", "00:00:01", "00:00:09", "00:01:01", "01:00:00", "05:52:13"
        ])
    }

    func test_countdown_should_readInHoursAndMinutes() {
        // Arrange
        let now = PrayerFixtures.date(2, 10)

        // Act
        let texts = [0, 30, 60, 60 * 60, 84 * 60].map {
            PrayerCountdown.text(from: now, to: now.addingTimeInterval(TimeInterval($0)))
        }

        // Assert
        XCTAssertEqual(texts, ["now", "in 1 min", "in 1 min", "in 1 hr", "in 1 hr 24 min"])
    }
}
