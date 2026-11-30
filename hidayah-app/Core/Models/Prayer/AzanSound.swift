//
//  AzanSound.swift
//  hidayah-app
//

import Foundation

/// What plays when a prayer begins.
///
/// The azan recordings aren't in the app yet. To add one, put
/// `azan_<name>.caf` (30 seconds at most, or iOS plays its own sound) in
/// `Resources/Azan`, and `azan_<name>_fajr.caf` beside it for Fajr's azan;
/// it becomes selectable by itself.
enum AzanSound: String, Codable, CaseIterable, Identifiable, Sendable {
    /// The phone's notification sound.
    case system
    case silent
    case makkah
    case madinah
    case alAqsa

    var id: String { rawValue }

    var title: String {
        NSLocalizedString("prayer_azan_\(rawValue)", comment: "")
    }

    /// Whether this is a recording rather than a system behaviour.
    var isRecording: Bool {
        self != .system && self != .silent
    }

    /// The bundled file for `prayer`: Fajr's own recording when there is
    /// one, else the usual one. Nil when it isn't bundled.
    func fileName(for prayer: Prayer, isBundled: (String) -> Bool = Self.isBundled) -> String? {
        guard isRecording else { return nil }
        let base = "azan_\(rawValue)"
        let candidates = prayer == .fajr ? ["\(base)_fajr.caf", "\(base).caf"] : ["\(base).caf"]
        return candidates.first(where: isBundled)
    }

    func isAvailable(isBundled: (String) -> Bool = Self.isBundled) -> Bool {
        !isRecording || fileName(for: .dhuhr, isBundled: isBundled) != nil
    }

    static func isBundled(_ fileName: String) -> Bool {
        Bundle.main.url(forResource: fileName, withExtension: nil) != nil
    }
}
