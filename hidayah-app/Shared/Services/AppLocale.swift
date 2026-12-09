//
//  AppLocale.swift
//  hidayah-app
//

import Foundation

extension Locale {
    /// The language the app's strings are being shown in (en, ms or id).
    ///
    /// Use this rather than `.current` for date text that sits next to
    /// translated strings: a device set to a language the app doesn't support
    /// falls back to English strings, and month names should match them.
    static var appLanguage: Locale {
        Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    }
}
