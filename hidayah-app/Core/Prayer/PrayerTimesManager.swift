//
//  PrayerTimesManager.swift
//  hidayah-app
//

import CoreLocation
import Foundation
import Observation
import WidgetKit

/// The prayer times facade: the user's settings, the downloaded timetable
/// and everything that follows from them (the widget's copy, the azan
/// notifications and the Watch).
///
/// A timetable covers several weeks and is kept on the device, so times show
/// offline. Nothing is downloaded until the user sets up a place.
@MainActor
@Observable
final class PrayerTimesManager {
    static let shared = PrayerTimesManager(
        service: AppEnvironment.isRunningUnitTests
            ? OfflinePrayerTimesService()
            : PrayerTimesService(apiClientService: APIClientService()),
        eSolat: AppEnvironment.isRunningUnitTests
            ? OfflineESolatService()
            : ESolatService(apiClientService: APIClientService()),
        hosted: AppEnvironment.isRunningUnitTests
            ? OfflineHostedTimetableService()
            : HostedTimetableService(apiClientService: APIClientService())
    )

    enum Problem: Equatable {
        case locationDenied
        case locationUnavailable
        /// The download failed; times saved earlier still show.
        case downloadFailed
        /// The sun doesn't rise or set normally here, so there are no times
        /// to go by.
        case noTimes
    }

    /// Days downloaded at a time, starting from yesterday.
    static let timetableDays = 45
    /// Downloads again once fewer days than this are left.
    static let minimumDaysAhead = 14
    /// How far the device moves before the place changes.
    static let movedDistance: CLLocationDistance = 5_000
    /// How long until the server is asked for JAKIM's zones again.
    static let zonesAge: TimeInterval = 6 * 60 * 60
    /// The same, when it couldn't be reached.
    static let zonesRetryAge: TimeInterval = 60 * 60

    private(set) var settings: PrayerSettings
    private(set) var schedule: PrayerSchedule?
    /// JAKIM's zones: the bundled list until a later one downloads.
    private(set) var zones = JakimZoneList.bundled
    private(set) var isRefreshing = false
    private(set) var problem: Problem?
    /// Follows the feature flag. While off nothing is shared or scheduled,
    /// but the settings are kept.
    private(set) var isEnabled = false

    /// The schedule while the feature is on.
    var activeSchedule: PrayerSchedule? {
        isEnabled ? schedule : nil
    }

    /// Called when the schedule or `isEnabled` changes, for the Watch.
    @ObservationIgnored var onChange: (() -> Void)?

    @ObservationIgnored private var timetable: PrayerTimetable?
    @ObservationIgnored private var nextZonesCheck: Date?
    @ObservationIgnored private let loader: PrayerTimetableLoader
    @ObservationIgnored private let hosted: HostedTimetableServiceable
    @ObservationIgnored private let locator: PrayerLocating
    @ObservationIgnored private let scheduler: PrayerNotificationScheduler
    @ObservationIgnored private let store: UserDefaults?
    @ObservationIgnored private let reloadWidgets: () -> Void
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var needsAnotherRefresh = false

    init(
        service: PrayerTimesServiceable,
        eSolat: ESolatServiceable = OfflineESolatService(),
        hosted: HostedTimetableServiceable = OfflineHostedTimetableService(),
        locator: PrayerLocating? = nil,
        scheduler: PrayerNotificationScheduler = .shared,
        store: UserDefaults? = Storage.userDefaults,
        reloadWidgets: @escaping () -> Void = {
            WidgetCenter.shared.reloadTimelines(ofKind: "PrayerWidget")
        },
        now: @escaping () -> Date = Date.init
    ) {
        loader = PrayerTimetableLoader(aladhan: service, eSolat: eSolat, hosted: hosted)
        self.hosted = hosted
        self.locator = locator ?? CoreLocationPrayerLocator()
        self.scheduler = scheduler
        self.store = store
        self.reloadWidgets = reloadWidgets
        self.now = now

        settings = Self.load(.prayerSettings, from: store) ?? PrayerSettings()
        timetable = Self.load(.prayerTimetable, from: store)
        if let saved: JakimZoneList = Self.load(.jakimZones, from: store), saved.replaces(zones) {
            zones = saved
        }
        adoptZones()
    }

    /// Whether the user has chosen where the times are for.
    var hasPlace: Bool { settings.placeMode != nil }

    /// The authority behind the times shown.
    var methodName: String? { timetable?.methodName }
    var source: PrayerTimesSource { timetable?.source ?? .aladhan }
    /// The zone behind the times shown, when they are JAKIM's own.
    var timetableZone: String? { source == .eSolat ? timetable?.basis.jakimZone : nil }

    /// The JAKIM zone the settings lead to; nil when JAKIM's times don't
    /// apply.
    var jakimZone: JakimZone? {
        guard let basis, basis.usesJAKIM else { return nil }
        return basis.jakimZone.flatMap(zones.zone)
    }

    /// The Kemenag city the settings lead to; nil when Kemenag's times
    /// don't apply.
    var kemenagCity: KemenagCity? {
        guard let basis, basis.authority == .kemenag else { return nil }
        return basis.kemenagCity.flatMap(KemenagCity.city)
    }

    /// The latest of the five prayers to have begun at `date`; nil while the
    /// feature is off or there are no times for that day.
    func latestPrayer(at date: Date) -> PrayerMoment? {
        guard isEnabled, let schedule, schedule.day(at: date) != nil else { return nil }
        return schedule.latestPrayer(at: date)
    }

    // MARK: - Feature flag

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        publish()
    }

    /// Clears what an earlier launch left behind when the feature starts
    /// off, such as pending notifications.
    func clearIfDisabled() {
        if !isEnabled { publish() }
    }

    // MARK: - Settings

    /// Changes the settings, and downloads again when the times themselves
    /// change.
    func update(_ change: (inout PrayerSettings) -> Void) {
        let before = settings
        change(&settings)
        guard settings != before else { return }
        if settings.jakimZone != before.jakimZone { settings.jakimZoneList = zones.version }

        save(settings, as: .prayerSettings)
        schedule = timetable?.schedule(for: settings, zones: zones)
        publish()

        if basis != nil, basis != timetable?.basis {
            Task { await refresh(locating: false) }
        }
    }

    /// Follows the device, asking for location access if needed.
    func useCurrentLocation() async {
        do {
            let place = try await locator.currentPlace(requestsPermission: true)
            problem = nil
            update {
                $0.placeMode = .automatic
                $0.place = place
                $0.jakimZone = nil
                $0.kemenagCity = nil
            }
            await refresh(locating: false)
        } catch {
            problem = Self.problem(for: error)
        }
    }

    func usePlace(_ place: PrayerPlace) async {
        problem = nil
        update {
            $0.placeMode = .manual
            $0.place = place
            $0.jakimZone = nil
            $0.kemenagCity = nil
        }
        await refresh(locating: false)
    }

    func places(matching text: String) async throws -> [PrayerPlace] {
        try await locator.places(matching: text)
    }

    // MARK: - Refreshing

    /// Brings the times up to date. Follows the device first when
    /// `locating`, and only downloads when the saved timetable can't be
    /// used. A refresh already running is joined, then run once more in case
    /// the settings changed under it.
    func refresh(locating: Bool = true) async {
        guard isEnabled, hasPlace else { return }

        if let refreshTask {
            needsAnotherRefresh = true
            await refreshTask.value
            return
        }

        isRefreshing = true
        let task = Task {
            var locates = locating
            repeat {
                needsAnotherRefresh = false
                await performRefresh(locating: locates)
                locates = false
            } while needsAnotherRefresh
        }
        refreshTask = task
        await task.value
        refreshTask = nil
        isRefreshing = false
    }

    private func performRefresh(locating: Bool) async {
        var locationProblem: Problem?
        if locating, settings.placeMode == .automatic {
            locationProblem = await followDevice()
        }
        await refreshZones()

        guard let basis, let place = settings.place else {
            problem = locationProblem
            return
        }

        if let timetable, timetable.covers(basis: basis, now: now()) {
            problem = schedule?.day(at: now()) == nil ? .noTimes : locationProblem
            publish()
            return
        }

        let start = now().addingTimeInterval(-24 * 60 * 60)
        guard let result = try? await loader.load(
            basis: basis,
            from: start,
            days: Self.timetableDays
        ) else {
            problem = .downloadFailed
            publish()
            return
        }
        // The settings moved on while this downloaded; the refresh they
        // asked for replaces it.
        guard basis == self.basis else { return }

        let timetable = PrayerTimetable(
            basis: basis,
            placeName: place.name,
            methodName: result.methodName,
            days: result.days,
            downloadedAt: now(),
            source: result.source,
            isFallback: result.isFallback
        )
        self.timetable = timetable
        save(timetable, as: .prayerTimetable)
        schedule = timetable.schedule(for: settings, zones: zones)
        problem = schedule?.day(at: now()) == nil ? .noTimes : locationProblem
        publish()
    }

    /// Looks for a later list of JAKIM's zones now and then, while it
    /// matters. Without an answer the list already here is kept.
    private func refreshZones() async {
        guard basis?.usesJAKIM == true else { return }
        if let nextZonesCheck, now() < nextZonesCheck { return }

        let list = try? await hosted.getJakimZones()
        nextZonesCheck = now().addingTimeInterval(list == nil ? Self.zonesRetryAge : Self.zonesAge)
        guard let list, list.replaces(zones) else { return }
        zones = list
        save(list, as: .jakimZones)
        adoptZones()
    }

    /// Brings the chosen zone and the saved times in line with `zones`.
    private func adoptZones() {
        let before = settings
        settings.adopt(zones)
        if settings != before { save(settings, as: .prayerSettings) }

        // These could be another area's times, so none show until the right
        // ones download.
        if timetable?.isForReassignedZone(in: zones) == true { timetable = nil }
        schedule = timetable?.schedule(for: settings, zones: zones)
    }

    /// Moves the place to the device's when it has gone far enough.
    private func followDevice() async -> Problem? {
        do {
            let found = try await locator.currentPlace(requestsPermission: false)
            guard settings.placeMode == .automatic else { return nil }
            if hasMoved(to: found) {
                settings.place = found
                save(settings, as: .prayerSettings)
            }
            return nil
        } catch {
            let problem = Self.problem(for: error)
            // With a place already known, a missed fix isn't worth a
            // warning; losing access is, since the place stops following.
            return problem == .locationDenied || settings.place == nil ? problem : nil
        }
    }

    private func hasMoved(to place: PrayerPlace) -> Bool {
        guard let current = settings.place, current.timeZoneID == place.timeZoneID else { return true }
        return QiblaMath.distance(
            from: CLLocationCoordinate2D(latitude: current.latitude, longitude: current.longitude),
            to: CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        ) > Self.movedDistance
    }

    /// What the current settings ask the API for; nil without a place.
    private var basis: PrayerTimesQuery.Basis? {
        guard let place = settings.place else { return nil }
        let zone = zoneID(for: place)
        return PrayerTimesQuery.Basis(
            latitude: place.latitude,
            longitude: place.longitude,
            timeZoneID: place.timeZoneID,
            methodID: settings.methodID,
            asrMethod: settings.asrMethod,
            highLatitudeRule: settings.highLatitudeRule,
            jakimZone: zone,
            kemenagCity: cityID(for: place),
            jakimZoneList: zone == nil ? nil : zones.version
        )
    }

    private func zoneID(for place: PrayerPlace) -> String? {
        guard JakimZone.covers(timeZoneID: place.timeZoneID) else { return nil }
        return settings.jakimZone
            ?? zones.nearest(latitude: place.latitude, longitude: place.longitude)?.id
    }

    private func cityID(for place: PrayerPlace) -> String? {
        guard KemenagCity.covers(timeZoneID: place.timeZoneID) else { return nil }
        return settings.kemenagCity.flatMap(KemenagCity.city)?.id
            ?? KemenagCity.nearest(latitude: place.latitude, longitude: place.longitude)?.id
    }

    private static func problem(for error: Error) -> Problem {
        (error as? PrayerLocationError) == .denied ? .locationDenied : .locationUnavailable
    }

    // MARK: - Publishing

    /// Hands the schedule to the widget, the notifications and the Watch.
    private func publish() {
        let shared = isEnabled ? schedule : nil
        let key = Storage.StorageKey.prayerSchedule.rawValue
        let previous: PrayerSchedule? = Self.load(.prayerSchedule, from: store)

        if shared != previous {
            if let shared {
                save(shared, as: .prayerSchedule)
            } else {
                store?.removeObject(forKey: key)
            }
            reloadWidgets()
        }

        scheduler.sync(schedule: shared, settings: settings, now: now())
        onChange?()
    }

    private func save<T: Encodable>(_ value: T, as key: Storage.StorageKey) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        store?.set(data, forKey: key.rawValue)
    }

    private static func load<T: Decodable>(
        _ key: Storage.StorageKey,
        from store: UserDefaults?
    ) -> T? {
        guard let data = store?.data(forKey: key.rawValue) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}

/// The times as downloaded, before the user's adjustments.
struct PrayerTimetable: Codable, Equatable, Sendable {
    let basis: PrayerTimesQuery.Basis
    let placeName: String
    let methodName: String?
    let days: [PrayerDay]
    let downloadedAt: Date
    var source: PrayerTimesSource? = nil
    var isFallback: Bool? = nil

    /// Authorities revise their times now and then.
    static let maximumAge: TimeInterval = 7 * 24 * 60 * 60
    /// How long Aladhan stands in before e-Solat is asked again.
    static let fallbackAge: TimeInterval = 60 * 60

    /// Whether these are e-Solat's times for a code saved before JAKIM gave
    /// it to another area.
    func isForReassignedZone(in zones: JakimZoneList) -> Bool {
        guard source == .eSolat, let zone = basis.jakimZone else { return false }
        return zones.wasReassigned(zone, since: basis.jakimZoneList ?? 1)
    }

    func schedule(for settings: PrayerSettings, zones: JakimZoneList) -> PrayerSchedule {
        let minutes = settings.adjustmentsByPrayer
        let hidden = Prayer.optional.filter(settings.isHidden)
        return PrayerSchedule(
            placeName: placeName,
            timeZoneID: basis.timeZoneID,
            days: days.map { $0.adjusted(by: minutes) },
            hidden: hidden.isEmpty ? nil : hidden,
            zoneName: zoneName(in: zones)
        )
    }

    /// The official area the times are for, when it isn't just the place:
    /// the JAKIM zone's districts or the Kemenag city.
    private func zoneName(in zones: JakimZoneList) -> String? {
        switch source {
        case .eSolat: return basis.jakimZone.flatMap(zones.zone)?.name
        case .kemenag: return basis.kemenagCity.flatMap(KemenagCity.city)?.name
        case .muis, .aladhan, nil: return nil
        }
    }

    /// Whether these times answer `basis` for long enough to skip a
    /// download.
    @MainActor
    func covers(basis: PrayerTimesQuery.Basis, now: Date) -> Bool {
        guard basis == self.basis else { return false }

        let age = now.timeIntervalSince(downloadedAt)
        guard age >= 0, age < (isFallback == true ? Self.fallbackAge : Self.maximumAge) else { return false }

        let timeZone = TimeZone(identifier: basis.timeZoneID) ?? .current
        let ahead = now.addingTimeInterval(
            TimeInterval(PrayerTimesManager.minimumDaysAhead * 24 * 60 * 60)
        )
        let todayKey = PrayerSchedule.dayKey(for: now, in: timeZone)
        let aheadKey = PrayerSchedule.dayKey(for: ahead, in: timeZone)
        let keys = days.map(\.dayKey)

        // A place with days that have no times (near the poles) would
        // otherwise download on every refresh.
        if keys.contains(todayKey), let last = keys.last, last >= aheadKey { return true }
        return age < 24 * 60 * 60
    }
}
