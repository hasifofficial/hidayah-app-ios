//
//  WatchPrayerState.swift
//  hidayah-app
//

import Foundation

/// Prayer times as the iPhone sends them to the Watch. Left out of the
/// application context while the feature is off, so the Watch hides it.
struct WatchPrayerState: Codable, Equatable {
    /// Several days' times, so the Watch works away from the iPhone. Nil
    /// until a place is set up on the iPhone.
    let schedule: PrayerSchedule?

    /// Days sent at a time, starting from yesterday.
    static let days = 9
}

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
