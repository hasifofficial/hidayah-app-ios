//
//  AppLanguage.swift
//  hidayah-app
//

import Foundation

/// The language the app's own text is shown in: the device's, or one the
/// app is translated into.
enum AppLanguage: String, CaseIterable, Sendable {
    case system
    case english = "en"
    case malay = "ms"
    case chinese = "zh-Hans"
    case tamil = "ta"
    case indonesian = "id"

    /// Each language by its own name, so it can be found whatever language
    /// the app is in; Follow Device is translated.
    var title: String {
        switch self {
        case .system:
            return NSLocalizedString("setting_language_system", comment: "")
        case .english:
            return "English"
        case .malay:
            return "Bahasa Melayu"
        case .chinese:
            return "简体中文"
        case .tamil:
            return "தமிழ்"
        case .indonesian:
            return "Bahasa Indonesia"
        }
    }
}

/// Keeps the app's language where iOS looks for it: `AppleLanguages` in the
/// app's own defaults, the same value Settings › Hidayah › Language writes.
/// iOS reads it only at launch, so a change shows the next time the app
/// opens.
final class AppLanguageStore: @unchecked Sendable {
    static let shared = AppLanguageStore(
        domain: AppEnvironment.isRunningUnitTests
            ? "com.hasifofficial.simple-quran.tests.language"
            : Bundle.main.bundleIdentifier ?? "com.hasifofficial.simple-quran"
    )

    private static let key = "AppleLanguages"

    private let domain: String
    private let defaults: UserDefaults

    /// `domain` is the defaults domain to keep it in: the app's bundle
    /// identifier, or a suite name in tests.
    init(domain: String) {
        self.domain = domain
        defaults = domain == Bundle.main.bundleIdentifier
            ? .standard
            : UserDefaults(suiteName: domain) ?? .standard
    }

    /// Read from the app's own domain only: `UserDefaults.standard` would
    /// fall through to the device's languages when the app has none.
    var language: AppLanguage {
        let languages = defaults.persistentDomain(forName: domain)?[Self.key] as? [String]
        guard let code = languages?.first else { return .system }

        return AppLanguage.allCases.first {
            $0 != .system && (code == $0.rawValue || code.hasPrefix($0.rawValue + "-"))
        } ?? .system
    }

    func setLanguage(_ language: AppLanguage) {
        if language == .system {
            defaults.removeObject(forKey: Self.key)
        } else {
            defaults.set([language.rawValue], forKey: Self.key)
        }
    }
}
