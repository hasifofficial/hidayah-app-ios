//
//  Storage.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

enum AppEnvironment {
    /// True when the process hosts unit tests. Shared instances then use
    /// isolated storage so tests never read or overwrite the user's data.
    static let isRunningUnitTests = ProcessInfo.processInfo
        .environment["XCTestConfigurationFilePath"] != nil
}

class Storage {
    // UserDefaults is documented as thread-safe but is not marked Sendable.
    nonisolated(unsafe) static let userDefaults = UserDefaults(
        suiteName: AppEnvironment.isRunningUnitTests
            ? "com.hasifofficial.simple-quran.tests"
            : "group.com.hasifofficial.simple-quran"
    )

    enum StorageKey: String, CaseIterable {
        case selectedRecitation
        case selectedTranslation
        case allowKahfReminder
        case allowTrackerCheerleader
        case trackerCheerState
        case widgetContext
        case quranArabicFontSize
        case quranShowTranslation
        case quranReadingMode
        case mushafShowsSpread
        case mushafScrollsVertically
        case trackerActiveDayKey
        case trackerStartDayKey
        case trackerDayStartMinutes
        case trackerCategoryOrder
        case hasMigratedToSwiftData
        case whatsNewLastSeenVersion
        case homeShortcuts
        case rakaatLastPrayer
        case rakaatFocusScreen
        case featureFlagConfig
        case prayerSettings
        case prayerTimetable
        case jakimZones
        case prayerSchedule
        case tasbihFreeCountVibrateInterval
        case haidMadhab
        case quranLastRead
        case quranShowNotes
        case quranShowTajweed
        case hisnTranslationLanguage
        case appAppearance
        case mathuratArabicFontSize
        case mathuratShowTranslation
        case mathuratEdition
        case mathuratTranslationLanguage
        case hisnArabicFontSize
        case hisnShowTranslation
        case hasSplitReadingSettings
        /// Settings > Developer shown in a Release build (tap the version 10 times).
        case developerMode

        // Written only by Simple Quran 1.0–1.2. Read once by
        // HidayahStore's legacy import, then removed.
        case bookmarkRecitations
        case trackerContext
    }

    /// Tajweed Colors until the reader turns them off, in List mode and
    /// the Mushaf alike.
    static let showsTajweedByDefault = true

    static func save(_ key: StorageKey, _ value: Any) {
        userDefaults?.set(value, forKey: key.rawValue)
    }

    static func loadObject<T>(key: StorageKey) -> T? where T: Decodable {
        if let data = userDefaults?.value(forKey: key.rawValue) as? Data {
            do {
                return try JSONDecoder().decode(T.self, from: data) as T
            } catch {
                return nil
            }
        }
        
        return nil
    }
    
    static func load(key: StorageKey) -> Any? {
        return userDefaults?.value(forKey: key.rawValue)
    }
    
    static func delete(_ key: StorageKey) {
        userDefaults?.removeObject(forKey: key.rawValue)
    }
}
