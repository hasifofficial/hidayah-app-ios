//
//  PrayerSettingsViewModel.swift
//  hidayah-app
//

import AVFoundation
import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class PrayerSettingsViewModel {
    enum Selection: String, Identifiable {
        case method
        case zone
        case city
        case asr
        case highLatitude
        case reminder
        case tone

        var id: String { rawValue }

        var title: String {
            NSLocalizedString("prayer_setting_\(rawValue)_title", comment: "")
        }

        /// Lists long enough to want a search field.
        var searchPrompt: String? {
            self == .city ? NSLocalizedString("prayer_city_search", comment: "") : nil
        }
    }

    enum SearchState: Equatable {
        case idle
        case searching
        case results([PrayerPlace])
        case failed
    }

    let manager: PrayerTimesManager

    /// False once the user has turned the app's notifications off in the
    /// system settings.
    private(set) var isNotificationAllowed = true
    private(set) var isLocating = false
    private(set) var searchState: SearchState = .idle
    private(set) var previewingSound: AzanSound?

    @ObservationIgnored private let notificationsAllowed: () async -> Bool
    @ObservationIgnored private let searchDelay: Duration
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var previewTask: Task<Void, Never>?
    @ObservationIgnored private var searchTask: Task<Void, Never>?

    init(
        manager: PrayerTimesManager = .shared,
        notificationsAllowed: @escaping () async -> Bool = {
            await UNUserNotificationCenter.current()
                .notificationSettings().authorizationStatus != .denied
        },
        searchDelay: Duration = .milliseconds(400)
    ) {
        self.manager = manager
        self.notificationsAllowed = notificationsAllowed
        self.searchDelay = searchDelay
    }

    private var settings: PrayerSettings { manager.settings }

    // MARK: - Values

    var placeValue: String {
        guard let place = settings.place, settings.placeMode != nil else {
            return NSLocalizedString("prayer_place_not_set", comment: "")
        }
        return place.name
    }

    var isAutomaticPlace: Bool { settings.placeMode == .automatic }

    /// "Automatic" with the authority it led to, or the one chosen.
    var methodValue: String {
        if let id = settings.methodID {
            return PrayerCalculationMethod.name(forID: id)
                ?? NSLocalizedString("prayer_method_automatic", comment: "")
        }
        return NSLocalizedString("prayer_method_automatic", comment: "")
    }

    /// Only Malaysia has JAKIM zones; nil hides the setting.
    var zoneValue: String? {
        guard let zone = manager.jakimZone else { return nil }
        return settings.jakimZone == nil
            ? String(format: NSLocalizedString("prayer_zone_automatic_format", comment: ""), zone.id)
            : zone.id
    }

    /// Only Indonesia has Kemenag cities; nil hides the setting.
    var cityValue: String? {
        guard let city = manager.kemenagCity else { return nil }
        return settings.kemenagCity == nil
            ? String(format: NSLocalizedString("prayer_zone_automatic_format", comment: ""), city.name)
            : city.name
    }

    var reminderValue: String {
        PrayerTimesFormatter.reminder(settings.reminderMinutes)
    }

    var notificationsValue: String {
        guard settings.notificationsEnabled else {
            return NSLocalizedString("prayer_notifications_off", comment: "")
        }
        let count = Prayer.obligatory.filter(settings.notifies).count
        return count == Prayer.obligatory.count
            ? NSLocalizedString("prayer_notifications_all", comment: "")
            : String(
                format: NSLocalizedString("prayer_notifications_some", comment: ""),
                count,
                Prayer.obligatory.count
            )
    }

    // MARK: - Selections

    func items(for selection: Selection) -> [ItemSelector] {
        switch selection {
        case .method:
            let automatic = ItemSelector(
                title: NSLocalizedString("prayer_method_automatic_choice", comment: ""),
                value: "",
                item: nil
            )
            return [automatic] + PrayerCalculationMethod.all.map {
                ItemSelector(title: $0.name, value: "\($0.id)", item: nil)
            }
        case .zone:
            let automatic = ItemSelector(
                title: NSLocalizedString("prayer_zone_automatic_choice", comment: ""),
                value: "",
                item: nil
            )
            return [automatic] + manager.zones.zones.map {
                ItemSelector(title: "\($0.id) · \($0.name)", value: $0.id, item: nil)
            }
        case .city:
            let automatic = ItemSelector(
                title: NSLocalizedString("prayer_city_automatic_choice", comment: ""),
                value: "",
                item: nil
            )
            return [automatic] + KemenagCity.all.map {
                ItemSelector(title: "\($0.name) · \($0.province)", value: $0.id, item: nil)
            }
        case .asr:
            return AsrMethod.allCases.map {
                ItemSelector(title: $0.title, value: "\($0.rawValue)", item: nil)
            }
        case .highLatitude:
            return HighLatitudeRule.allCases.map {
                ItemSelector(title: $0.title, value: "\($0.rawValue)", item: nil)
            }
        case .tone:
            return PrayerMessageTone.allCases.map {
                ItemSelector(title: $0.title, value: $0.rawValue, item: nil)
            }
        case .reminder:
            return PrayerSettings.reminderChoices.map {
                ItemSelector(title: PrayerTimesFormatter.reminder($0), value: "\($0)", item: nil)
            }
        }
    }

    func selectedValue(for selection: Selection) -> String {
        switch selection {
        case .method:
            return settings.methodID.map(String.init) ?? ""
        case .zone:
            return settings.jakimZone ?? ""
        case .city:
            return settings.kemenagCity ?? ""
        case .asr:
            return "\(settings.asrMethod.rawValue)"
        case .highLatitude:
            return "\(settings.highLatitudeRule.rawValue)"
        case .tone:
            return settings.messageTone.rawValue
        case .reminder:
            return "\(settings.reminderMinutes)"
        }
    }

    func select(_ item: ItemSelector, for selection: Selection) {
        let number = Int(item.value)
        manager.update { settings in
            switch selection {
            case .method:
                settings.methodID = number
            case .zone:
                settings.jakimZone = manager.zones.zone(item.value)?.id
            case .city:
                settings.kemenagCity = KemenagCity.city(item.value)?.id
            case .asr:
                settings.asrMethod = number.flatMap(AsrMethod.init) ?? .standard
            case .highLatitude:
                settings.highLatitudeRule = number.flatMap(HighLatitudeRule.init) ?? .angleBased
            case .tone:
                settings.messageTone = PrayerMessageTone(rawValue: item.value) ?? .simple
            case .reminder:
                settings.reminderMinutes = number ?? 0
            }
        }
    }

    // MARK: - Shown times

    func isShown(_ prayer: Prayer) -> Bool {
        !settings.isHidden(prayer)
    }

    func setShown(_ shown: Bool, for prayer: Prayer) {
        manager.update { $0.setHidden(!shown, for: prayer) }
    }

    var visiblePrayers: [Prayer] { settings.visiblePrayers }

    var visibleSunnah: [Prayer] { Prayer.sunnah.filter(isShown) }

    // MARK: - Adjustments

    func adjustment(for prayer: Prayer) -> Int {
        settings.adjustment(for: prayer)
    }

    func setAdjustment(_ minutes: Int, for prayer: Prayer) {
        manager.update { $0.setAdjustment(minutes, for: prayer) }
    }

    var hasAdjustments: Bool { !settings.adjustments.isEmpty }

    func resetAdjustments() {
        manager.update { $0.adjustments = [:] }
    }

    /// The time with its adjustment, for today.
    func todayTime(_ prayer: Prayer, now: Date = Date()) -> String? {
        guard let schedule = manager.schedule, let day = schedule.day(at: now) else { return nil }
        return schedule.timeText(day.time(prayer))
    }

    // MARK: - Notifications

    var notificationsEnabled: Bool { settings.notificationsEnabled }

    func setNotificationsEnabled(_ enabled: Bool) {
        manager.update { $0.notificationsEnabled = enabled }
    }

    func notifies(_ prayer: Prayer) -> Bool {
        settings.notifies(prayer)
    }

    func setNotifies(_ notifies: Bool, for prayer: Prayer) {
        manager.update { $0.setNotifies(notifies, for: prayer) }
    }

    func checkNotificationAccess() async {
        isNotificationAllowed = await notificationsAllowed()
    }

    // MARK: - Message

    var toneValue: String { settings.messageTone.title }

    /// The next notification as it will read, or one for Maghrib before
    /// there are times.
    func messagePreview(now: Date = Date()) -> (title: String, body: String) {
        let schedule = manager.schedule ?? .sample(on: now)
        let next = schedule.next(after: now)
        let prayer = next?.prayer ?? .maghrib
        let time = next.map { " · \(schedule.timeText($0.date))" } ?? ""
        return (
            prayer.displayName + time,
            settings.messageTone.message(for: prayer, placeName: schedule.placeName)
        )
    }

    // MARK: - Azan

    var azanSound: AzanSound { settings.azanSound }

    func selectAzan(_ sound: AzanSound) {
        guard sound.isAvailable() else { return }
        manager.update { $0.azanSound = sound }
        preview(sound)
    }

    func stopPreview() {
        previewTask?.cancel()
        player?.stop()
        player = nil
        previewingSound = nil
    }

    private func preview(_ sound: AzanSound) {
        stopPreview()
        guard let file = sound.fileName(for: .dhuhr),
              let url = Bundle.main.url(forResource: file, withExtension: nil),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            return
        }
        self.player = player
        previewingSound = sound
        player.play()
        previewTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(player.duration))
            guard !Task.isCancelled else { return }
            self?.stopPreview()
        }
    }

    // MARK: - Place

    func useCurrentLocation() async {
        guard !isLocating else { return }
        isLocating = true
        await manager.useCurrentLocation()
        isLocating = false
    }

    func selectPlace(_ place: PrayerPlace) async {
        await manager.usePlace(place)
    }

    var locationProblem: String? {
        switch manager.problem {
        case .locationDenied, .locationUnavailable:
            return manager.problem.map(PrayerTimesFormatter.problem)
        default:
            return nil
        }
    }

    /// Searches once the typing pauses.
    func search(_ text: String) {
        searchTask?.cancel()
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else {
            searchState = .idle
            return
        }

        searchState = .searching
        searchTask = Task {
            try? await Task.sleep(for: searchDelay)
            guard !Task.isCancelled else { return }
            do {
                let places = try await manager.places(matching: query)
                guard !Task.isCancelled else { return }
                searchState = .results(places)
            } catch {
                guard !Task.isCancelled else { return }
                searchState = .failed
            }
        }
    }
}
