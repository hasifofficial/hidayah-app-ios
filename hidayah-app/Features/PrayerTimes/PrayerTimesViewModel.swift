//
//  PrayerTimesViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

@MainActor
@Observable
final class PrayerTimesViewModel {
    let manager: PrayerTimesManager

    /// Days from today the list shows; 0 is today.
    private(set) var dayOffset = 0
    private(set) var isLocating = false

    @ObservationIgnored private let now: () -> Date

    init(manager: PrayerTimesManager = .shared, now: @escaping () -> Date = Date.init) {
        self.manager = manager
        self.now = now
    }

    enum Content: Equatable {
        /// No place chosen yet.
        case setUp
        case loading
        /// A place, but no times for it.
        case unavailable
        case times(PrayerSchedule)
    }

    var content: Content {
        guard manager.hasPlace else { return .setUp }
        if let schedule = manager.schedule, schedule.day(at: now()) != nil {
            return .times(schedule)
        }
        return manager.isRefreshing ? .loading : .unavailable
    }

    /// Whether the setup (notifications, azan, wording and sunnah times)
    /// is shown over the screen: until it is done, and once to people who
    /// set up a place in 2.0.
    var needsSetup: Bool { !manager.settings.hasCompletedSetup }

    var problemText: String? {
        manager.problem.map(PrayerTimesFormatter.problem)
    }

    /// Where the shown day's times come from.
    var sourceText: String? {
        sourceName.map { String(format: NSLocalizedString("prayer_source_format", comment: ""), $0) }
    }

    /// The name of the shown day's source, as it reads in `sourceText`.
    var sourceName: String? {
        guard let day = shownDay else { return nil }
        let name: String
        switch day.source ?? .aladhan {
        case .eSolat:
            name = NSLocalizedString("prayer_source_esolat", comment: "")
        case .muis:
            name = NSLocalizedString("prayer_source_muis", comment: "")
        case .kemenag:
            name = NSLocalizedString("prayer_source_kemenag", comment: "")
        case .aladhan:
            name = NSLocalizedString("prayer_source_aladhan", comment: "")
        }
        return name
    }

    /// The website of the shown day's source.
    var sourceURL: URL? {
        guard let day = shownDay else { return nil }
        return (day.source ?? .aladhan).website
    }

    // MARK: - Days

    /// A moment in the day the list shows.
    private var shownDate: Date {
        let timeZone = manager.schedule?.timeZone ?? .current
        return PrayerSchedule.calendar(in: timeZone)
            .date(byAdding: .day, value: dayOffset, to: now()) ?? now()
    }

    var shownDay: PrayerDay? {
        manager.schedule?.day(at: shownDate)
    }

    var isToday: Bool { dayOffset == 0 }

    var canGoBack: Bool { hasDay(atOffset: dayOffset - 1) }
    var canGoForward: Bool { hasDay(atOffset: dayOffset + 1) }

    func goBack() {
        if canGoBack { dayOffset -= 1 }
    }

    func goForward() {
        if canGoForward { dayOffset += 1 }
    }

    func goToToday() {
        dayOffset = 0
    }

    private func hasDay(atOffset offset: Int) -> Bool {
        guard let schedule = manager.schedule,
              let date = PrayerSchedule.calendar(in: schedule.timeZone)
                .date(byAdding: .day, value: offset, to: now()) else {
            return false
        }
        return schedule.day(at: date) != nil
    }

    var dayTitle: String {
        switch dayOffset {
        case 0:
            return NSLocalizedString("prayer_day_today", comment: "")
        case 1:
            return NSLocalizedString("prayer_day_tomorrow", comment: "")
        case -1:
            return NSLocalizedString("prayer_day_yesterday", comment: "")
        default:
            return HomeDateFormatter.gregorian(shownDate, timeZone: manager.schedule?.timeZone ?? .current)
        }
    }

    var hijriText: String {
        HomeDateFormatter.hijri(shownDate, timeZone: manager.schedule?.timeZone ?? .current)
    }

    // MARK: - Notifications

    func notifies(_ prayer: Prayer) -> Bool {
        manager.settings.notificationsEnabled && manager.settings.notifies(prayer)
    }

    func toggleNotification(for prayer: Prayer) {
        let turnsOn = !notifies(prayer)
        manager.update { settings in
            if turnsOn, !settings.notificationsEnabled {
                // Turning one on shouldn't bring back the others.
                settings.notificationsEnabled = true
                Prayer.allCases.forEach { settings.setNotifies(false, for: $0) }
            }
            settings.setNotifies(turnsOn, for: prayer)
        }
    }

    // MARK: - Actions

    func useCurrentLocation() async {
        guard !isLocating else { return }
        isLocating = true
        await manager.useCurrentLocation()
        isLocating = false
    }

    func refresh() async {
        await manager.refresh()
    }
}
