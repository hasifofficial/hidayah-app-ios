//
//  WatchMessage+Prayer.swift
//  hidayah-app
//

import Foundation

/// The prayer times in the Watch link's messages. Apart from
/// `WatchPrayerState` so the Watch widgets can read the state without the
/// rest of the link.
extension WatchMessage {
    static let prayerStateKey = "prayerState"

    static func payload(for state: WatchPrayerState) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(state) else { return nil }
        return [prayerStateKey: data]
    }

    static func prayerState(from payload: [String: Any]) -> WatchPrayerState? {
        guard let data = payload[prayerStateKey] as? Data else { return nil }
        return try? JSONDecoder().decode(WatchPrayerState.self, from: data)
    }
}
