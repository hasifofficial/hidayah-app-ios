//
//  FeatureFlags.swift
//  hidayah-app
//

import Foundation
import Observation

/// The flag keys the app reads. Keys in the file that aren't listed here
/// are kept but unused.
enum FeatureFlagKey: String, CaseIterable, Sendable {
    case isQuranEnabled
    case isMathuratEnabled
    case isHisnulMuslimEnabled
    case isTasbihEnabled
    case isQiblaEnabled
    case isRakaatTrackerEnabled
    case isQadaFastingEnabled
    case isHaidTrackerEnabled
    case isIstiqamahTrackerEnabled
    case isPrayerTimeEnabled
    /// bool: shows the AR button on the Qibla screen. Off unless the file
    /// turns it on; the Qibla flag must be on too.
    case isQiblaAREnabled
    /// json: the surah numbers in Quran Quick Access, in order, such as
    /// `[18, 36, 67]`. `[]` hides the section.
    case quranQuickAccessSurahs
    /// json: the iOS What's New screen, `{ "version": "2.1", "pages": [ {
    /// "image", "title", "description", "position" } ] }`. Replaces the
    /// bundled pages; `"pages": []` shows no What's New. Android reads its
    /// own `androidWhatsNewPagesConfig`, since its versions differ.
    case iosWhatsNewPagesConfig
}

/// The remote feature flags, read from the backend on launch and whenever
/// the app comes back to the foreground.
///
/// Until the first download finishes it uses the last good file saved on
/// the device; with neither, every flag has its built-in default, so the
/// app works offline. A file that can't be read is ignored and the saved
/// one stays. Turning a feature off only hides it: its data is kept.
@MainActor
@Observable
final class FeatureFlags {
    static let shared = FeatureFlags(
        store: Storage.userDefaults,
        service: AppEnvironment.isRunningUnitTests
            ? OfflineFeatureService()
            : FeatureService(apiClientService: APIClientService(), deviceID: DeviceID.current)
    )

    private(set) var values: [String: FeatureFlagValue]

    @ObservationIgnored private let store: UserDefaults?
    @ObservationIgnored private let service: FeatureServiceable
    @ObservationIgnored private let appVersion: String
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(
        store: UserDefaults?,
        service: FeatureServiceable,
        appVersion: String = AppVersion.current
    ) {
        self.store = store
        self.service = service
        self.appVersion = appVersion

        if let data = store?.data(forKey: Storage.StorageKey.featureFlagConfig.rawValue),
           let saved = try? JSONDecoder().decode(FeatureFlagResponse.self, from: data),
           let config = try? FeatureFlagConfig.resolve(saved, appVersion: appVersion) {
            values = config.flags
        } else {
            values = [:]
        }
    }

    // MARK: Reading

    /// Whether a main feature should show: its flag, or the feature's
    /// built-in default when the file doesn't set it.
    func isEnabled(_ feature: AppFeature) -> Bool {
        bool(feature.flagKey.rawValue, default: feature.isEnabledByDefault)
    }

    /// The features the file turns off.
    var availability: FeatureAvailability {
        FeatureAvailability(disabled: Set(AppFeature.allCases.filter { !isEnabled($0) }))
    }

    func bool(_ key: String, default defaultValue: Bool) -> Bool {
        if case .bool(let value) = values[key] { return value }
        return defaultValue
    }

    func int(_ key: String, default defaultValue: Int) -> Int {
        if case .int(let value) = values[key] { return value }
        return defaultValue
    }

    /// Int flags are read as doubles too, so `1` works where `1.0` is meant.
    func double(_ key: String, default defaultValue: Double) -> Double {
        switch values[key] {
        case .double(let value):
            return value
        case .int(let value):
            return Double(value)
        default:
            return defaultValue
        }
    }

    func string(_ key: String, default defaultValue: String) -> String {
        if case .string(let value) = values[key] { return value }
        return defaultValue
    }

    func json(_ key: String) -> JSONValue? {
        if case .json(let value) = values[key] { return value }
        return nil
    }

    /// The What's New screen to show: the one in the config when it has
    /// one, else `fallback`. Nil when it has no pages.
    func whatsNew(_ fallback: WhatsNewRelease?) -> WhatsNewRelease? {
        let release = WhatsNewRelease(config: json(FeatureFlagKey.iosWhatsNewPagesConfig.rawValue))
            ?? fallback

        guard let release, !release.features.isEmpty else { return nil }
        return release
    }

    /// Whether the Qibla screen offers the AR view.
    var isQiblaAREnabled: Bool {
        bool(FeatureFlagKey.isQiblaAREnabled.rawValue, default: false)
    }

    /// The surahs Quran Quick Access shows, in order.
    var quickAccessSurahNumbers: [Int] {
        QuickAccessSurahs.numbers(from: json(FeatureFlagKey.quranQuickAccessSurahs.rawValue))
    }

    // MARK: Refreshing

    /// Downloads the file and applies it. A refresh already running is
    /// joined instead of starting another.
    func refresh() async {
        if let refreshTask {
            await refreshTask.value
            return
        }

        let task = Task { await download() }
        refreshTask = task
        await task.value
        refreshTask = nil
    }

    private func download() async {
        guard let response = try? await service.getFeatureFlags(),
              let config = try? FeatureFlagConfig.resolve(response, appVersion: appVersion) else {
            return
        }

        if let data = try? JSONEncoder().encode(response) {
            store?.set(data, forKey: Storage.StorageKey.featureFlagConfig.rawValue)
        }
        if values != config.flags {
            values = config.flags
        }
    }
}

extension AppFeature {
    /// The flag that shows or hides this feature everywhere in the app.
    var flagKey: FeatureFlagKey {
        switch self {
        case .quran:
            return .isQuranEnabled
        case .mathurat:
            return .isMathuratEnabled
        case .hisn:
            return .isHisnulMuslimEnabled
        case .tasbih:
            return .isTasbihEnabled
        case .qibla:
            return .isQiblaEnabled
        case .rakaat:
            return .isRakaatTrackerEnabled
        case .qada:
            return .isQadaFastingEnabled
        case .haid:
            return .isHaidTrackerEnabled
        case .prayer:
            return .isPrayerTimeEnabled
        case .tracker:
            return .isIstiqamahTrackerEnabled
        }
    }

    /// Whether the feature shows when the config doesn't set its flag (key
    /// missing or wrong type, or no config downloaded yet). Quran,
    /// Al-Mathurat and the Istiqamah Tracker are on without the config;
    /// Haid & Nifas and Hisnul Muslim stay hidden until the config turns
    /// them on.
    var isEnabledByDefault: Bool {
        switch self {
        case .quran, .mathurat, .tracker:
            return true
        case .hisn, .prayer, .tasbih, .qibla, .rakaat, .qada, .haid:
            return false
        }
    }
}
