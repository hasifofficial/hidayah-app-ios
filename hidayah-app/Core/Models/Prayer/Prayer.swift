//
//  Prayer.swift
//  hidayah-app
//

import Foundation

/// The times of day the prayer times feature shows, in order. Shared with
/// the widget and the Watch, so it uses Foundation only.
enum Prayer: String, Codable, CaseIterable, Identifiable, Sendable {
    case fajr
    /// The end of Fajr. Shown in the list, but it isn't a prayer.
    case sunrise
    /// The start of the sunnah Dhuha time, once the sun is a spear's height
    /// up.
    case israk
    case dhuha
    case dhuhr
    case asr
    case maghrib
    case isha

    /// The five daily prayers.
    static let obligatory: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

    /// Sunnah prayers, which only notify when asked to.
    static let sunnah: [Prayer] = [.israk, .dhuha]

    /// Times the user can hide; the five prayers always show.
    static let optional: [Prayer] = [.sunrise, .israk, .dhuha]

    var id: String { rawValue }

    var isObligatory: Bool { Self.obligatory.contains(self) }
    var isSunnah: Bool { Self.sunnah.contains(self) }
    /// Everything but sunrise can notify.
    var canNotify: Bool { isObligatory || isSunnah }

    var displayName: String {
        NSLocalizedString("prayer_name_\(rawValue)", comment: "")
    }

    /// The scene drawn for this time of day.
    var illustration: String {
        "IllustrationPrayer\(rawValue.prefix(1).uppercased())\(rawValue.dropFirst())"
    }
}
