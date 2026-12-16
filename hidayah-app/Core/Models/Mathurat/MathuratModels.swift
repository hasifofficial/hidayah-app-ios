//
//  MathuratModels.swift
//  hidayah-app
//

import Foundation

enum MathuratTime: String, CaseIterable, Sendable {
    case morning
    case evening

    /// Without prayer times, evening starts at 15:00 local time and
    /// everything before it, from midnight, is morning.
    static let eveningStartHour = 15

    /// Morning runs from Fajr until Asr, and evening from Asr until the next
    /// Fajr, by `prayers` when they cover `date`; otherwise by the clock.
    static func current(
        at date: Date,
        prayers: PrayerSchedule? = nil,
        calendar: Calendar = .current
    ) -> MathuratTime {
        if let start = boundaries(of: prayers, covering: date).last(where: { $0.date <= date }) {
            return start.prayer == .fajr ? .morning : .evening
        }
        return calendar.component(.hour, from: date) < eveningStartHour
            ? .morning
            : .evening
    }

    /// The next moment the time of day changes: the next Fajr or Asr, or
    /// without prayer times 15:00 today, or midnight.
    static func nextChange(
        after date: Date,
        prayers: PrayerSchedule? = nil,
        calendar: Calendar = .current
    ) -> Date {
        if let next = boundaries(of: prayers, covering: date).first(where: { $0.date > date }) {
            return next.date
        }
        let startOfDay = calendar.startOfDay(for: date)
        let eveningStart = calendar.date(
            byAdding: .hour,
            value: eveningStartHour,
            to: startOfDay
        ) ?? date
        if date < eveningStart {
            return eveningStart
        }
        return calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? date
    }

    /// The Fajr and Asr times of `prayers`, when it has the day of `date`.
    private static func boundaries(
        of prayers: PrayerSchedule?,
        covering date: Date
    ) -> [PrayerMoment] {
        guard let prayers, prayers.day(at: date) != nil else { return [] }
        return prayers.moments.filter { $0.prayer == .fajr || $0.prayer == .asr }
    }

    var titleKey: String {
        "mathurat_time_\(rawValue)"
    }

    var labelKey: String {
        "mathurat_label_\(rawValue)"
    }

    var icon: String {
        switch self {
        case .morning:
            return "sunrise.fill"
        case .evening:
            return "moon.stars.fill"
        }
    }

    /// The illustration on the reading screen's header card.
    var illustration: String {
        switch self {
        case .morning:
            return "IllustrationMathurat"
        case .evening:
            return Illustration.mathuratEvening
        }
    }
}

/// The two arrangements of Al-Mathurat the app has: the short Sughra and
/// the long Kubra from the JAKIM booklet.
enum MathuratEdition: String, CaseIterable, Sendable {
    case sughra
    case kubra

    /// The file in `Mathurat.bundle` holding the edition.
    var fileName: String {
        "\(rawValue).json"
    }

    var titleKey: String {
        "mathurat_edition_\(rawValue)"
    }

    /// The edition the reader picked, Sughra until they pick one.
    static func saved(in store: UserDefaults? = Storage.userDefaults) -> MathuratEdition {
        store?.string(forKey: Storage.StorageKey.mathuratEdition.rawValue)
            .flatMap(MathuratEdition.init(rawValue:))
            ?? .sughra
    }

    func save(to store: UserDefaults? = Storage.userDefaults) {
        store?.set(rawValue, forKey: Storage.StorageKey.mathuratEdition.rawValue)
    }
}

/// The languages Al-Mathurat is translated into.
enum MathuratLanguage: String, CaseIterable, Sendable {
    // In the order the picker lists them, the default first.
    case english = "en"
    case malay = "ms"
    case indonesian = "id"

    /// The translation the reader picked, English until they pick one.
    static func saved(
        in store: UserDefaults? = Storage.userDefaults,
        fallback: @autoclosure () -> MathuratLanguage = .english
    ) -> MathuratLanguage {
        store?.string(forKey: Storage.StorageKey.mathuratTranslationLanguage.rawValue)
            .flatMap(MathuratLanguage.init(rawValue:))
            ?? fallback()
    }

    func save(to store: UserDefaults? = Storage.userDefaults) {
        store?.set(rawValue, forKey: Storage.StorageKey.mathuratTranslationLanguage.rawValue)
    }

    /// The language's name in that language, as language pickers show it.
    var nativeName: String {
        switch self {
        case .malay:
            return "Bahasa Melayu"
        case .english:
            return "English"
        case .indonesian:
            return "Bahasa Indonesia"
        }
    }
}

/// One dhikr, du'a or Quran passage of Al-Mathurat.
struct MathuratEntry: Identifiable, Equatable, Sendable {
    enum Reading: String, Decodable, Sendable {
        case morning
        case evening
        case both

        func includes(_ time: MathuratTime) -> Bool {
            switch self {
            case .both:
                return true
            case .morning:
                return time == .morning
            case .evening:
                return time == .evening
            }
        }
    }

    /// The source's row id, stable across morning and evening.
    let id: Int
    /// The entry's place in the reading order. Morning and evening variants
    /// of the same dhikr share it, so it is unique only within a session;
    /// deep links use it.
    let order: Int
    /// The passage's or du'a's name, e.g. "Al-Baqara (255)".
    let title: String?
    let repeatCount: Int
    let reading: Reading
    let arabic: String
    let translation: String
}

// MARK: - Decoding

/// The layout of the files in `Mathurat.bundle`. A title or translation is
/// one text per language code (`ms`, `en`, `id`), or a single text used
/// for every language.
struct MathuratFileDTO: Decodable {
    let entries: [MathuratEntryDTO]

    func entries(
        for time: MathuratTime,
        in language: MathuratLanguage = .malay
    ) -> [MathuratEntry] {
        entries
            .sorted { ($0.order, $0.id) < ($1.order, $1.id) }
            .map { $0.entry(in: language) }
            .filter { $0.reading.includes(time) }
    }
}

/// A text given once, or once per language.
enum MathuratTextDTO: Decodable, Equatable {
    case single(String)
    case translated([String: String])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            self = .single(text)
        } else {
            self = .translated(try container.decode([String: String].self))
        }
    }

    /// The text in `language`, else the Malay, else any there is.
    func text(in language: MathuratLanguage) -> String {
        switch self {
        case .single(let text):
            return text
        case .translated(let texts):
            for code in [language.rawValue, MathuratLanguage.malay.rawValue] {
                if let text = texts[code],
                   !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return text
                }
            }
            return texts.keys.sorted().first.flatMap { texts[$0] } ?? ""
        }
    }
}

struct MathuratEntryDTO: Decodable {
    let id: Int
    let order: Int
    let title: MathuratTextDTO
    let repeatCount: Int
    let time: MathuratEntry.Reading
    let arabic: String
    let translation: MathuratTextDTO

    enum CodingKeys: String, CodingKey {
        case id
        case order
        case title
        case repeatCount = "repeat"
        case time
        case arabic
        case translation
    }

    func entry(in language: MathuratLanguage) -> MathuratEntry {
        let title = title.text(in: language)
        return MathuratEntry(
            id: id,
            order: order,
            title: title.isEmpty ? nil : title,
            repeatCount: max(repeatCount, 1),
            reading: time,
            arabic: arabic,
            translation: translation.text(in: language)
        )
    }
}
