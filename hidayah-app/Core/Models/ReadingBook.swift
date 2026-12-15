//
//  ReadingBook.swift
//  hidayah-app
//

import Foundation

/// A book with its own reading settings: the Quran, Al-Mathurat and
/// Hisnul Muslim each keep their Arabic text size and translation switch.
enum ReadingBook: String, CaseIterable, Sendable {
    case quran
    case mathurat
    case hisn

    static let defaultArabicFontSize = 22.0
    static let showsTranslationByDefault = true

    var arabicFontSizeKey: Storage.StorageKey {
        switch self {
        case .quran:
            return .quranArabicFontSize
        case .mathurat:
            return .mathuratArabicFontSize
        case .hisn:
            return .hisnArabicFontSize
        }
    }

    var showTranslationKey: Storage.StorageKey {
        switch self {
        case .quran:
            return .quranShowTranslation
        case .mathurat:
            return .mathuratShowTranslation
        case .hisn:
            return .hisnShowTranslation
        }
    }

    /// Before 2.2 Al-Mathurat and Hisnul Muslim used the Quran's text size
    /// and translation switch. Once, on the first launch since, they start
    /// from the Quran's values so nothing looks different; from then on
    /// each is set on its own.
    static func splitReadingSettingsIfNeeded(in store: UserDefaults? = Storage.userDefaults) {
        guard let store,
              !store.bool(forKey: Storage.StorageKey.hasSplitReadingSettings.rawValue) else {
            return
        }

        for book in allCases where book != .quran {
            for (from, to) in [
                (ReadingBook.quran.arabicFontSizeKey, book.arabicFontSizeKey),
                (ReadingBook.quran.showTranslationKey, book.showTranslationKey)
            ] {
                guard store.object(forKey: to.rawValue) == nil,
                      let value = store.object(forKey: from.rawValue) else { continue }

                store.set(value, forKey: to.rawValue)
            }
        }

        store.set(true, forKey: Storage.StorageKey.hasSplitReadingSettings.rawValue)
    }
}
