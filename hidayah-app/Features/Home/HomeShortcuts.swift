//
//  HomeShortcuts.swift
//  hidayah-app
//

import CoreGraphics
import Foundation

/// The features the user pins as shortcuts on Home, before the "All" tile.
/// Stored as comma-separated `AppFeature` raw values so Home can watch the
/// setting with `@AppStorage`.
enum HomeShortcuts {
    /// How many shortcuts fit beside the "All" tile on an iPhone.
    static let limit = 3
    /// How many can be picked on a wide screen, where fewer than the lower
    /// bound would leave the row looking empty.
    static let wideRange = 4...6
    static let defaults: [AppFeature] = [.quran, .mathurat, .tasbih]

    /// Fills the row on wide screens until the user picks enough for one, in
    /// this order. Prayer times and the tracker come last because Today shows
    /// them too. Haid is left out: it is private, so it only shows on Home
    /// when picked.
    private static let extras: [AppFeature] = [
        .quran, .mathurat, .tasbih, .hisn, .qibla, .rakaat, .qada, .prayer, .tracker
    ]

    /// The width each tile gets before the row takes one more.
    private static let wideTileWidth: CGFloat = 105
    static let tileSpacing: CGFloat = 10

    /// The shortcuts for a row `width` points wide, before the "All" tile.
    /// An iPhone shows the first few picked ones.
    static func features(
        picked: [AppFeature],
        fitting width: CGFloat,
        isEnabled: (AppFeature) -> Bool = { _ in true }
    ) -> [AppFeature] {
        let tiles = Int((width + tileSpacing) / (wideTileWidth + tileSpacing))
        let count = tiles - 1
        guard count > limit else {
            return Array(picked.filter(isEnabled).prefix(limit))
        }
        return Array(wideFeatures(picked: picked, isEnabled: isEnabled).prefix(count))
    }

    /// Every shortcut a wide screen shows: the picked ones, filled up with
    /// extras when only an iPhone's worth is picked.
    static func wideFeatures(
        picked: [AppFeature],
        isEnabled: (AppFeature) -> Bool = { _ in true }
    ) -> [AppFeature] {
        let picked = picked.filter(isEnabled)
        guard picked.count < wideRange.lowerBound else { return picked }

        let more = extras.filter { isEnabled($0) && !picked.contains($0) }
        return Array((picked + more).prefix(wideRange.upperBound))
    }

    /// The shortcuts in `raw`, in order. Unknown or repeated features are
    /// dropped (a feature removed in a later version, say), and the result
    /// falls back to the defaults when nothing usable is left.
    static func decode(_ raw: String?) -> [AppFeature] {
        var features: [AppFeature] = []
        for value in (raw ?? "").split(separator: ",") {
            guard let feature = AppFeature(rawValue: String(value)),
                  !features.contains(feature) else { continue }
            features.append(feature)
        }
        let usable = Array(features.prefix(wideRange.upperBound))
        return usable.isEmpty ? defaults : usable
    }

    static func encode(_ features: [AppFeature]) -> String {
        features.map(\.rawValue).joined(separator: ",")
    }

    static func load(from store: UserDefaults? = Storage.userDefaults) -> [AppFeature] {
        decode(store?.string(forKey: Storage.StorageKey.homeShortcuts.rawValue))
    }

    static func save(_ features: [AppFeature], to store: UserDefaults? = Storage.userDefaults) {
        store?.set(encode(features), forKey: Storage.StorageKey.homeShortcuts.rawValue)
    }
}
