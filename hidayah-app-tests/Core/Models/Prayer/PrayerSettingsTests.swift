//
//  PrayerSettingsTests.swift
//  hidayah-app-tests
//

import AVFoundation
import XCTest
@testable import hidayah_app

final class PrayerSettingsTests: XCTestCase {
    func test_place_should_roundCoordinates() {
        // Arrange & Act
        let place = PrayerPlace(
            name: "X", latitude: 3.139003, longitude: 101.686855, timeZoneID: "Asia/Kuala_Lumpur"
        )

        // Assert
        XCTAssertEqual(place.latitude, 3.14)
        XCTAssertEqual(place.longitude, 101.69)
    }

    func test_adopt_should_moveAZoneSavedBeforeTheCodesChanged() throws {
        // Arrange
        let saved = Data(#"{"jakimZone":"SWK08"}"#.utf8)
        var sut = try JSONDecoder().decode(PrayerSettings.self, from: saved)

        // Act
        sut.adopt(.bundled)
        var again = try JSONDecoder().decode(PrayerSettings.self, from: JSONEncoder().encode(sut))
        again.adopt(.bundled)

        // Assert
        XCTAssertEqual(sut.jakimZone, "SWK12")
        XCTAssertEqual(again, sut)
    }

    func test_adopt_should_keepAZoneFromTheSameList() {
        // Arrange
        var sut = PrayerSettings()
        sut.jakimZone = "SWK08"
        sut.jakimZoneList = JakimZoneList.bundled.version

        // Act
        sut.adopt(.bundled)

        // Assert
        XCTAssertEqual(sut.jakimZone, "SWK08")
    }

    func test_setAdjustment_should_clampAndDropZero() {
        // Arrange
        var sut = PrayerSettings()

        // Act
        sut.setAdjustment(99, for: .fajr)
        sut.setAdjustment(2, for: .asr)
        sut.setAdjustment(0, for: .asr)

        // Assert
        XCTAssertEqual(sut.adjustments, ["fajr": 30])
        XCTAssertEqual(sut.adjustmentsByPrayer, [.fajr: 30])
    }

    func test_notifies_should_neverIncludeSunrise() {
        // Arrange
        let sut = PrayerSettings()

        // Act
        let notifying = Prayer.allCases.filter(sut.notifies)

        // Assert
        XCTAssertEqual(notifying, Prayer.obligatory)
    }

    func test_setNotifies_should_turnSunnahOnAndOff() {
        // Arrange
        var sut = PrayerSettings()

        // Act
        sut.setNotifies(true, for: .dhuha)
        let on = sut.notifies(.dhuha)
        sut.setNotifies(false, for: .dhuha)

        // Assert
        XCTAssertTrue(on)
        XCTAssertFalse(sut.notifies(.dhuha))
    }

    func test_setHidden_should_onlyHideOptionalTimes() {
        // Arrange
        var sut = PrayerSettings()

        // Act
        Prayer.allCases.forEach { sut.setHidden(true, for: $0) }

        // Assert
        XCTAssertEqual(sut.visiblePrayers, Prayer.obligatory)
    }

    func test_setHidden_should_muteUntilShownAgain() {
        // Arrange
        var sut = PrayerSettings()
        sut.setNotifies(true, for: .dhuha)

        // Act
        sut.setHidden(true, for: .dhuha)
        let whileHidden = sut.notifies(.dhuha)
        sut.setHidden(false, for: .dhuha)

        // Assert
        XCTAssertFalse(whileHidden)
        XCTAssertTrue(sut.notifies(.dhuha))
    }

    func test_decode_should_useDefaults_when_valuesAreMissingOrUnknown() throws {
        // Arrange
        let json = #"{"methodID":17,"azanSound":"fromTheFuture","asrMethod":9}"#

        // Act
        let sut = try JSONDecoder().decode(PrayerSettings.self, from: Data(json.utf8))

        // Assert
        var expected = PrayerSettings()
        expected.methodID = 17
        XCTAssertEqual(sut, expected)
    }

    func test_decode_should_needSetup_when_savedWithAPlaceBeforeTheSetupExisted() throws {
        // Arrange
        let json = #"{"placeMode":"manual","place":{"name":"Kuala Lumpur","latitude":3.14,"longitude":101.69,"timeZoneID":"Asia/Kuala_Lumpur"}}"#

        // Act
        let sut = try JSONDecoder().decode(PrayerSettings.self, from: Data(json.utf8))

        // Assert
        XCTAssertNotNil(sut.place)
        XCTAssertFalse(sut.hasCompletedSetup)
    }

    func test_decode_should_needSetup_when_savedWithoutAPlace() throws {
        // Arrange
        let json = #"{"azanSound":"silent"}"#

        // Act
        let sut = try JSONDecoder().decode(PrayerSettings.self, from: Data(json.utf8))

        // Assert
        XCTAssertFalse(sut.hasCompletedSetup)
    }

    func test_encode_should_roundTrip() throws {
        // Arrange
        var settings = PrayerSettings()
        settings.placeMode = .manual
        settings.place = PrayerFixtures.place
        settings.asrMethod = .hanafi
        settings.reminderMinutes = 10
        settings.azanSound = .silent
        settings.messageTone = .encouraging
        settings.setNotifies(false, for: .fajr)

        // Act
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(PrayerSettings.self, from: data)

        // Assert
        XCTAssertEqual(decoded, settings)
    }

    func test_azanSound_should_onlyOfferSystemAndSilent_when_nothingIsBundled() {
        // Arrange & Act
        let available = AzanSound.allCases.filter { $0.isAvailable(isBundled: { _ in false }) }

        // Assert
        XCTAssertEqual(available, [.system, .silent])
    }

    func test_azanSound_should_preferFajrsOwnRecording() {
        // Arrange
        let bundled: Set<String> = ["azan_mishary1.caf", "azan_mishary1_fajr.caf"]

        // Act
        let fajr = AzanSound.mishary1.fileName(for: .fajr, isBundled: bundled.contains)
        let asr = AzanSound.mishary1.fileName(for: .asr, isBundled: bundled.contains)
        let fallback = AzanSound.mishary1.fileName(for: .fajr) { $0 == "azan_mishary1.caf" }

        // Assert
        XCTAssertEqual(fajr, "azan_mishary1_fajr.caf")
        XCTAssertEqual(asr, "azan_mishary1.caf")
        XCTAssertEqual(fallback, "azan_mishary1.caf")
    }

    func test_azanSound_should_bundleRecordingsIOSCanPlay() throws {
        for sound in AzanSound.allCases where sound.isRecording {
            // Arrange
            let name = try XCTUnwrap(sound.fileName(for: .dhuhr), sound.rawValue)
            let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: nil))

            // Act
            let file = try AVAudioFile(forReading: url)
            let seconds = Double(file.length) / file.fileFormat.sampleRate

            // Assert
            XCTAssertLessThan(seconds, 30, name)
            XCTAssertFalse(sound.title.hasPrefix("prayer_"), name)
        }
    }
}
