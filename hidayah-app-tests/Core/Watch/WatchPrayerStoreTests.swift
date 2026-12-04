//
//  WatchPrayerStoreTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class WatchPrayerStoreTests: XCTestCase {
    private var suiteNames: [String] = []

    override func tearDown() {
        suiteNames.forEach { UserDefaults().removePersistentDomain(forName: $0) }
        super.tearDown()
    }

    private func makeDefaults() -> UserDefaults {
        let name = "WatchPrayerStoreTests.\(UUID().uuidString)"
        suiteNames.append(name)
        return UserDefaults(suiteName: name)!
    }

    func test_load_should_beNotSynced_when_nothingSaved() {
        // Arrange
        let sut = WatchPrayerStore(defaults: makeDefaults())

        // Act
        let status = sut.load()

        // Assert
        XCTAssertEqual(status, .notSynced)
    }

    func test_save_should_keepEachStatus() {
        // Arrange
        let sut = WatchPrayerStore(defaults: makeDefaults())
        let statuses: [WatchPrayerStatus] = [
            .schedule(PrayerFixtures.schedule(days: 1...2)),
            .off,
            .noPlace,
            .notSynced
        ]

        for status in statuses {
            // Act
            sut.save(status)

            // Assert
            XCTAssertEqual(sut.load(), status)
        }
    }

    func test_status_should_beOff_when_iPhoneSendsNoState() {
        // Arrange
        let state: WatchPrayerState? = nil

        // Act
        let status = WatchPrayerStatus(state)

        // Assert
        XCTAssertEqual(status, .off)
        XCTAssertNil(status.state)
    }

    func test_status_should_beNoPlace_when_stateHasNoSchedule() {
        // Arrange
        let state = WatchPrayerState(schedule: nil)

        // Act
        let status = WatchPrayerStatus(state)

        // Assert
        XCTAssertEqual(status, .noPlace)
        XCTAssertEqual(status.state, state)
    }

    func test_migrate_should_moveTimesFromTheWatchAppsDefaults() {
        // Arrange
        let legacy = makeDefaults()
        let schedule = PrayerFixtures.schedule(days: 1...2)
        legacy.set(try? JSONEncoder().encode(WatchPrayerState(schedule: schedule)), forKey: "watchPrayerState")
        let sut = WatchPrayerStore(defaults: makeDefaults())

        // Act
        sut.migrate(from: legacy)

        // Assert
        XCTAssertEqual(sut.load(), .schedule(schedule))
        XCTAssertNil(legacy.data(forKey: "watchPrayerState"))
    }

    func test_migrate_should_keepNewerTimes_when_storeHasSome() {
        // Arrange
        let legacy = makeDefaults()
        legacy.set(
            try? JSONEncoder().encode(WatchPrayerState(schedule: PrayerFixtures.schedule(days: 1...2))),
            forKey: "watchPrayerState"
        )
        let sut = WatchPrayerStore(defaults: makeDefaults())
        sut.save(.off)

        // Act
        sut.migrate(from: legacy)

        // Assert
        XCTAssertEqual(sut.load(), .off)
    }
}
