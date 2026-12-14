//
//  HisnModels.swift
//  hidayah-app
//

import Foundation

/// The languages Hisnul Muslim is translated into: the app's own.
enum HisnLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case malay = "ms"
    case indonesian = "id"

    /// The language the app's strings are shown in; anything else is
    /// English, as the strings fall back to it.
    static func app(
        preferredLocalizations: [String] = Bundle.main.preferredLocalizations
    ) -> HisnLanguage {
        let code = preferredLocalizations.first.map {
            Locale(identifier: $0).language.languageCode?.identifier ?? $0
        }
        return code.flatMap(HisnLanguage.init(rawValue:)) ?? .english
    }

    /// The translation the reader picked, or the app's language until they
    /// pick one.
    static func saved(
        in store: UserDefaults? = Storage.userDefaults,
        fallback: @autoclosure () -> HisnLanguage = .app()
    ) -> HisnLanguage {
        store?.string(forKey: Storage.StorageKey.hisnTranslationLanguage.rawValue)
            .flatMap(HisnLanguage.init(rawValue:))
            ?? fallback()
    }

    func save(to store: UserDefaults? = Storage.userDefaults) {
        store?.set(rawValue, forKey: Storage.StorageKey.hisnTranslationLanguage.rawValue)
    }

    /// The language's name in that language, as language pickers show it.
    var nativeName: String {
        switch self {
        case .english:
            return "English"
        case .malay:
            return "Bahasa Melayu"
        case .indonesian:
            return "Bahasa Indonesia"
        }
    }
}

/// One du'a or dhikr of Hisnul Muslim.
struct HisnDua: Identifiable, Equatable, Sendable {
    /// The source's row id, unique across the book.
    let id: Int
    let arabic: String
    let translation: String
    /// Where the du'a is narrated, such as "Al-Bukhari [6312]". Empty when
    /// the source gives none.
    let reference: String
}

/// A chapter of Hisnul Muslim: the du'as for one occasion.
struct HisnChapter: Identifiable, Equatable, Sendable {
    /// The chapter's number in the book, starting at 1. Deep links use it.
    let id: Int
    let title: String
    let arabicTitle: String
    let duas: [HisnDua]

    /// Whether the title, in the app's language or Arabic, contains
    /// `query`, ignoring case and diacritics.
    func titleMatches(_ query: String) -> Bool {
        title.localizedStandardContains(query)
            || arabicTitle.localizedStandardContains(query)
    }

    /// Whether the title or any du'a's translation contains `query`.
    func matches(_ query: String) -> Bool {
        titleMatches(query)
            || duas.contains { $0.translation.localizedStandardContains(query) }
    }
}

// MARK: - Decoding

/// The layout of `HisnulMuslim.bundle/hisn.json`. Titles, translations and
/// references hold one text per language code (`en`, `ms`, `id`; titles
/// also `ar`).
struct HisnFileDTO: Decodable {
    let chapters: [HisnChapterDTO]

    func chapters(in language: HisnLanguage) -> [HisnChapter] {
        chapters
            .sorted { $0.id < $1.id }
            .map { $0.chapter(in: language) }
    }
}

struct HisnChapterDTO: Decodable {
    let id: Int
    let title: [String: String]
    let duas: [HisnDuaDTO]

    func chapter(in language: HisnLanguage) -> HisnChapter {
        HisnChapter(
            id: id,
            title: title.text(in: language),
            arabicTitle: title["ar"] ?? "",
            duas: duas
                .sorted { $0.id < $1.id }
                .map { $0.dua(in: language) }
        )
    }
}

struct HisnDuaDTO: Decodable {
    let id: Int
    let arabic: String
    let translation: [String: String]
    let reference: [String: String]

    func dua(in language: HisnLanguage) -> HisnDua {
        HisnDua(
            id: id,
            arabic: arabic,
            translation: translation.text(in: language),
            reference: reference.text(in: language)
        )
    }
}

private extension Dictionary where Key == String, Value == String {
    /// The text in `language`, or the English when that is missing or
    /// blank.
    func text(in language: HisnLanguage) -> String {
        if let text = self[language.rawValue],
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return text
        }
        return self[HisnLanguage.english.rawValue] ?? ""
    }
}

/// A bookmarked du'a. Du'a ids are unique across the book.
struct HisnBookmark: Equatable, Sendable {
    let duaID: Int
    let chapterID: Int
}

/// A bookmark matched to its chapter and du'a in the loaded book.
struct HisnBookmarkedDua: Identifiable, Equatable {
    let chapter: HisnChapter
    let dua: HisnDua
    /// The du'a's position in its chapter, starting at 1.
    let number: Int

    var id: Int { dua.id }
}
