//
//  MathuratModelsTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class MathuratModelsTests: XCTestCase {
    private let calendar = TrackerDayKey.calendar

    private func date(hour: Int, minute: Int = 0) -> Date {
        calendar.date(
            byAdding: .minute,
            value: hour * 60 + minute,
            to: calendar.startOfDay(for: TestClock.date(year: 2026, month: 11, day: 4))
        )!
    }

    func test_currentTime_should_switchToEveningAtThreePM() {
        // Arrange
        let beforeThree = date(hour: 14, minute: 59)
        let atThree = date(hour: 15)
        let afterMidnight = date(hour: 0, minute: 30)

        // Act
        let times = [beforeThree, atThree, afterMidnight].map {
            MathuratTime.current(at: $0, calendar: calendar)
        }

        // Assert
        XCTAssertEqual(times, [.morning, .evening, .morning])
    }

    func test_nextChange_should_beThreePMInMorningAndMidnightInEvening() {
        // Arrange
        let morning = date(hour: 9)
        let evening = date(hour: 20)

        // Act
        let fromMorning = MathuratTime.nextChange(after: morning, calendar: calendar)
        let fromEvening = MathuratTime.nextChange(after: evening, calendar: calendar)

        // Assert
        XCTAssertEqual(fromMorning, date(hour: 15))
        XCTAssertEqual(fromEvening, date(hour: 24))
    }

    func test_currentTime_should_runMorningFromFajrAndEveningFromAsr_when_prayerTimesKnown() {
        // Arrange
        let prayers = PrayerFixtures.schedule()
        let klCalendar = PrayerSchedule.calendar(in: PrayerFixtures.timeZone)
        let moments = [
            PrayerFixtures.date(10, 5, 40),
            PrayerFixtures.date(10, 5, 41),
            PrayerFixtures.date(10, 16, 25),
            PrayerFixtures.date(10, 16, 26),
            PrayerFixtures.date(10, 23, 30)
        ]

        // Act
        let times = moments.map {
            MathuratTime.current(at: $0, prayers: prayers, calendar: klCalendar)
        }

        // Assert
        XCTAssertEqual(times, [.evening, .morning, .morning, .evening, .evening])
    }

    func test_nextChange_should_beNextFajrOrAsr_when_prayerTimesKnown() {
        // Arrange
        let prayers = PrayerFixtures.schedule()
        let klCalendar = PrayerSchedule.calendar(in: PrayerFixtures.timeZone)

        // Act
        let beforeFajr = MathuratTime.nextChange(
            after: PrayerFixtures.date(10, 3), prayers: prayers, calendar: klCalendar
        )
        let morning = MathuratTime.nextChange(
            after: PrayerFixtures.date(10, 9), prayers: prayers, calendar: klCalendar
        )
        let evening = MathuratTime.nextChange(
            after: PrayerFixtures.date(10, 20), prayers: prayers, calendar: klCalendar
        )

        // Assert
        XCTAssertEqual(beforeFajr, PrayerFixtures.date(10, 5, 41))
        XCTAssertEqual(morning, PrayerFixtures.date(10, 16, 26))
        XCTAssertEqual(evening, PrayerFixtures.date(11, 5, 41))
    }

    func test_currentTime_should_useClock_when_prayerTimesMissTheDay() {
        // Arrange
        let prayers = PrayerFixtures.schedule(days: 1...5)
        let klCalendar = PrayerSchedule.calendar(in: PrayerFixtures.timeZone)
        let afternoon = PrayerFixtures.date(10, 15, 30)

        // Act
        let time = MathuratTime.current(at: afternoon, prayers: prayers, calendar: klCalendar)
        let next = MathuratTime.nextChange(after: afternoon, prayers: prayers, calendar: klCalendar)

        // Assert
        XCTAssertEqual(time, .evening)
        XCTAssertEqual(next, PrayerFixtures.date(11, 0))
    }

    func test_time_should_exposeKeysAndIcons() {
        // Arrange
        let times = MathuratTime.allCases

        // Act
        let titleKeys = times.map(\.titleKey)
        let labelKeys = times.map(\.labelKey)
        let icons = times.map(\.icon)

        // Assert
        XCTAssertEqual(titleKeys, ["mathurat_time_morning", "mathurat_time_evening"])
        XCTAssertEqual(labelKeys, ["mathurat_label_morning", "mathurat_label_evening"])
        XCTAssertEqual(icons, ["sunrise.fill", "moon.stars.fill"])
    }

    func test_reading_should_includeMatchingSessions() {
        // Arrange
        let readings: [MathuratEntry.Reading] = [.morning, .evening, .both]

        // Act
        let morning = readings.map { $0.includes(.morning) }
        let evening = readings.map { $0.includes(.evening) }

        // Assert
        XCTAssertEqual(morning, [true, false, true])
        XCTAssertEqual(evening, [false, true, true])
    }

    func test_decoding_should_orderFilterAndMapEntries() throws {
        // Arrange
        let json = #"""
        {"entries":[
          {"id":14,"order":13,"title":"","repeat":3,"time":"evening","arabic":"أمسينا","translation":"(Petang)"},
          {"id":2,"order":2,"title":"Al Fatihah (1-7)","repeat":1,"time":"both","arabic":"بسم الله","translation":"Dengan nama Allah"},
          {"id":13,"order":13,"title":"","repeat":3,"time":"morning","arabic":"أصبحنا","translation":"(Pagi)"},
          {"id":1,"order":1,"title":"","repeat":0,"time":"both","arabic":"أعوذ","translation":"Aku berlindung"}
        ]}
        """#
        let file = try JSONDecoder().decode(MathuratFileDTO.self, from: Data(json.utf8))

        // Act
        let morning = file.entries(for: .morning)
        let evening = file.entries(for: .evening)

        // Assert
        XCTAssertEqual(morning.map(\.id), [1, 2, 13])
        XCTAssertEqual(evening.map(\.id), [1, 2, 14])
        XCTAssertEqual(morning.map(\.order), [1, 2, 13])
        XCTAssertEqual(evening.map(\.order), [1, 2, 13])
        XCTAssertNil(morning[0].title)
        XCTAssertEqual(morning[0].repeatCount, 1)
        XCTAssertEqual(morning[1].title, "Al Fatihah (1-7)")
        XCTAssertEqual(morning[2].reading, .morning)
        XCTAssertEqual(morning[2].repeatCount, 3)
    }

    func test_decoding_should_pickTranslationAndTitleInLanguage() throws {
        // Arrange
        let json = #"""
        {"entries":[
          {"id":1,"order":1,"title":{"ms":"Ikrar","en":"Declaration of Faith","id":"Ikrar"},"repeat":3,"time":"both","arabic":"رضيت","translation":{"ms":"Aku telah redha","en":"I am pleased","id":"Aku rida"}}
        ]}
        """#
        let file = try JSONDecoder().decode(MathuratFileDTO.self, from: Data(json.utf8))

        // Act
        let english = file.entries(for: .morning, in: .english)
        let indonesian = file.entries(for: .morning, in: .indonesian)

        // Assert
        XCTAssertEqual(english.first?.title, "Declaration of Faith")
        XCTAssertEqual(english.first?.translation, "I am pleased")
        XCTAssertEqual(indonesian.first?.translation, "Aku rida")
    }

    func test_decoding_should_fallBackToMalay_when_languageMissingOrBlank() throws {
        // Arrange
        let json = #"""
        {"entries":[
          {"id":1,"order":1,"title":"Ikrar","repeat":1,"time":"both","arabic":"رضيت","translation":{"ms":"Aku telah redha","en":" "}}
        ]}
        """#
        let file = try JSONDecoder().decode(MathuratFileDTO.self, from: Data(json.utf8))

        // Act
        let english = file.entries(for: .evening, in: .english)
        let indonesian = file.entries(for: .evening, in: .indonesian)

        // Assert
        XCTAssertEqual(english.first?.translation, "Aku telah redha")
        XCTAssertEqual(indonesian.first?.translation, "Aku telah redha")
        XCTAssertEqual(english.first?.title, "Ikrar")
    }

    func test_language_should_beEnglish_when_noneSaved() {
        // Arrange
        let store = UserDefaults(suiteName: #function)!
        store.removePersistentDomain(forName: #function)

        // Act
        let language = MathuratLanguage.saved(in: store)

        // Assert
        XCTAssertEqual(language, .english)
    }
}
