//
//  WatchPrayerStore.swift
//  hidayah-app
//

import Foundation

/// What the Watch knows about the prayer times.
enum WatchPrayerStatus: Equatable, Sendable {
    /// Nothing has come from the iPhone yet.
    case notSynced
    /// The feature is off on the iPhone.
    case off
    /// On, but no place is set up on the iPhone.
    case noPlace
    case schedule(PrayerSchedule)

    init(_ state: WatchPrayerState?) {
        switch state?.schedule {
        case .some(let schedule): self = .schedule(schedule)
        case .none: self = state == nil ? .off : .noPlace
        }
    }

    /// The state as the iPhone sent it; nil until synced or while off.
    var state: WatchPrayerState? {
        switch self {
        case .notSynced, .off: return nil
        case .noPlace: return WatchPrayerState(schedule: nil)
        case .schedule(let schedule): return WatchPrayerState(schedule: schedule)
        }
    }
}

/// The Watch's saved prayer times, in an App Group so the Watch widgets read
/// what the Watch app last received. Watch only.
struct WatchPrayerStore {
    static let appGroup = "group.com.hasifofficial.simple-quran"
    /// The Watch widget that shows the next prayer.
    static let widgetKind = "WatchPrayerWidget"
    /// The Watch widget that lists the day's five prayers.
    static let dayWidgetKind = "WatchPrayerDayWidget"
    /// Both widgets, reloaded whenever the times change.
    static let widgetKinds = [widgetKind, dayWidgetKind]

    private static let stateKey = "watchPrayerState"
    private static let offKey = "watchPrayerOff"

    let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// The App Group's store. Copies across times an earlier version saved
    /// in the Watch app's own defaults, which the widgets can't read.
    static func shared(migratingFrom legacy: UserDefaults? = nil) -> WatchPrayerStore {
        let store = WatchPrayerStore(defaults: UserDefaults(suiteName: appGroup) ?? .standard)
        if let legacy, legacy !== store.defaults {
            store.migrate(from: legacy)
        }
        return store
    }

    func load() -> WatchPrayerStatus {
        if let data = defaults.data(forKey: Self.stateKey),
           let state = try? JSONDecoder().decode(WatchPrayerState.self, from: data) {
            return WatchPrayerStatus(state)
        }
        return defaults.bool(forKey: Self.offKey) ? .off : .notSynced
    }

    func save(_ status: WatchPrayerStatus) {
        switch status {
        case .notSynced:
            defaults.removeObject(forKey: Self.stateKey)
            defaults.removeObject(forKey: Self.offKey)
        case .off:
            defaults.removeObject(forKey: Self.stateKey)
            defaults.set(true, forKey: Self.offKey)
        case .noPlace, .schedule:
            guard let data = try? JSONEncoder().encode(status.state) else { return }
            defaults.set(data, forKey: Self.stateKey)
            defaults.removeObject(forKey: Self.offKey)
        }
    }

    /// Moves the saved times out of `legacy` unless this store already has
    /// its own.
    func migrate(from legacy: UserDefaults) {
        guard let data = legacy.data(forKey: Self.stateKey) else { return }
        if load() == .notSynced {
            defaults.set(data, forKey: Self.stateKey)
        }
        legacy.removeObject(forKey: Self.stateKey)
    }
}
