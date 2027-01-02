//
//  PrayerSettings.swift
//  hidayah-app
//

import Foundation

/// Where the prayer times are for.
struct PrayerPlace: Codable, Equatable, Sendable {
    let name: String
    /// "Selangor, Malaysia", to tell search results apart.
    let region: String?
    let latitude: Double
    let longitude: Double
    let timeZoneID: String

    /// Rounded to about a kilometre: close enough for prayer times, without
    /// telling the prayer times service exactly where the user is.
    init(name: String, region: String? = nil, latitude: Double, longitude: Double, timeZoneID: String) {
        self.name = name
        self.region = region
        self.latitude = (latitude * 100).rounded() / 100
        self.longitude = (longitude * 100).rounded() / 100
        self.timeZoneID = timeZoneID
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneID) ?? .current
    }
}

/// How the place is chosen.
enum PrayerPlaceMode: String, Codable, Sendable {
    /// Follows the device.
    case automatic
    /// A place the user picked.
    case manual
}

/// When Asr begins.
enum AsrMethod: Int, Codable, CaseIterable, Sendable {
    /// Shafi'i, Maliki and Hanbali.
    case standard = 0
    case hanafi = 1

    var title: String {
        NSLocalizedString(self == .standard ? "prayer_asr_standard" : "prayer_asr_hanafi", comment: "")
    }
}

/// How Fajr and Isha are found where the night is too short for twilight to
/// end. The raw values are the API's `latitudeAdjustmentMethod`.
enum HighLatitudeRule: Int, Codable, CaseIterable, Sendable {
    case middleOfNight = 1
    case seventhOfNight = 2
    case angleBased = 3

    var title: String {
        switch self {
        case .middleOfNight:
            return NSLocalizedString("prayer_latitude_middle", comment: "")
        case .seventhOfNight:
            return NSLocalizedString("prayer_latitude_seventh", comment: "")
        case .angleBased:
            return NSLocalizedString("prayer_latitude_angle", comment: "")
        }
    }
}

/// The user's prayer time choices.
struct PrayerSettings: Codable, Equatable, Sendable {
    var placeMode: PrayerPlaceMode?
    /// Nil until the user sets a place up.
    var place: PrayerPlace?

    /// The API's method id; nil lets the API pick the authority nearest to
    /// the place.
    var methodID: Int?
    /// The JAKIM zone the user chose; nil finds it from the place.
    var jakimZone: String?
    /// The `JakimZoneList.version` that `jakimZone` is a code from; nil is
    /// 1 (2.3 and earlier).
    var jakimZoneList: Int?
    /// The Kemenag city the user chose; nil finds it from the place.
    var kemenagCity: String?
    var asrMethod: AsrMethod = .standard
    var highLatitudeRule: HighLatitudeRule = .angleBased
    /// Minutes added to a time, by `Prayer` raw value. Zeroes are left out.
    var adjustments: [String: Int] = [:]

    /// The `Prayer.optional` times the user hides, by raw value.
    var hiddenTimes: Set<String> = []

    var notificationsEnabled = true
    /// The obligatory prayers that don't notify, by raw value.
    var mutedPrayers: Set<String> = []
    /// The sunnah prayers that do notify, by raw value. Off to begin with.
    var notifyingSunnah: Set<String> = []
    /// Minutes before each prayer for an extra reminder; 0 is off.
    var reminderMinutes = 0
    var azanSound: AzanSound = .system
    var messageTone: PrayerMessageTone = .simple

    /// Whether the user has been through the prayer times setup
    /// (notifications, azan, wording and which sunnah times show). Settings
    /// saved before the setup existed (2.0) don't have it, so people who
    /// update see the setup once too, with their choices already picked.
    var hasCompletedSetup = false

    static let adjustmentRange = -30...30
    static let reminderChoices = [0, 5, 10, 15, 30]

    func adjustment(for prayer: Prayer) -> Int {
        adjustments[prayer.rawValue] ?? 0
    }

    mutating func setAdjustment(_ minutes: Int, for prayer: Prayer) {
        let range = Self.adjustmentRange
        let clamped = min(max(minutes, range.lowerBound), range.upperBound)
        adjustments[prayer.rawValue] = clamped == 0 ? nil : clamped
    }

    var adjustmentsByPrayer: [Prayer: Int] {
        Dictionary(uniqueKeysWithValues: adjustments.compactMap { key, minutes in
            Prayer(rawValue: key).map { ($0, minutes) }
        })
    }

    func isHidden(_ prayer: Prayer) -> Bool {
        Prayer.optional.contains(prayer) && hiddenTimes.contains(prayer.rawValue)
    }

    mutating func setHidden(_ hidden: Bool, for prayer: Prayer) {
        guard Prayer.optional.contains(prayer) else { return }
        if hidden {
            hiddenTimes.insert(prayer.rawValue)
        } else {
            hiddenTimes.remove(prayer.rawValue)
        }
    }

    /// Moves a chosen zone to its code in `list`: SWK08 was Kuching before
    /// JAKIM gave it to Sibu.
    mutating func adopt(_ list: JakimZoneList) {
        guard let zone = jakimZone, jakimZoneList != list.version else { return }
        jakimZone = list.current(zone, from: jakimZoneList ?? 1, near: place)
        jakimZoneList = list.version
    }

    /// The times to show, in order.
    var visiblePrayers: [Prayer] {
        Prayer.allCases.filter { !isHidden($0) }
    }

    func notifies(_ prayer: Prayer) -> Bool {
        prayer.isSunnah
            // A hidden time keeps its choice for when it shows again.
            ? !isHidden(prayer) && notifyingSunnah.contains(prayer.rawValue)
            : prayer.isObligatory && !mutedPrayers.contains(prayer.rawValue)
    }

    mutating func setNotifies(_ notifies: Bool, for prayer: Prayer) {
        if prayer.isSunnah {
            if notifies {
                notifyingSunnah.insert(prayer.rawValue)
            } else {
                notifyingSunnah.remove(prayer.rawValue)
            }
            return
        }
        if notifies {
            mutedPrayers.remove(prayer.rawValue)
        } else {
            mutedPrayers.insert(prayer.rawValue)
        }
    }
}

extension PrayerSettings {
    private enum CodingKeys: String, CodingKey {
        case placeMode, place, methodID, jakimZone, jakimZoneList, kemenagCity, asrMethod, highLatitudeRule, adjustments
        case hiddenTimes, notificationsEnabled, mutedPrayers, notifyingSunnah, reminderMinutes, azanSound, messageTone
        case hasCompletedSetup
    }

    /// Anything missing or unknown falls back to its default, so settings
    /// saved by another version still load.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func value<T: Decodable>(_ key: CodingKeys, _ type: T.Type = T.self) -> T? {
            try? container.decodeIfPresent(T.self, forKey: key)
        }

        self.init()
        placeMode = value(.placeMode)
        place = value(.place)
        methodID = value(.methodID)
        jakimZone = value(.jakimZone)
        jakimZoneList = value(.jakimZoneList)
        kemenagCity = value(.kemenagCity)
        asrMethod = value(.asrMethod) ?? .standard
        highLatitudeRule = value(.highLatitudeRule) ?? .angleBased
        adjustments = value(.adjustments) ?? [:]
        hiddenTimes = value(.hiddenTimes) ?? []
        notificationsEnabled = value(.notificationsEnabled) ?? true
        mutedPrayers = value(.mutedPrayers) ?? []
        notifyingSunnah = value(.notifyingSunnah) ?? []
        reminderMinutes = value(.reminderMinutes) ?? 0
        azanSound = value(.azanSound) ?? .system
        messageTone = value(.messageTone) ?? .simple
        hasCompletedSetup = value(.hasCompletedSetup) ?? false
    }
}
