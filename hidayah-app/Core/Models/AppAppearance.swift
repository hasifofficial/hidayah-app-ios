//
//  AppAppearance.swift
//  hidayah-app
//

import Foundation

/// Whether the app follows the device's light or dark setting or keeps to
/// one of them. Kept under `appAppearance`.
enum AppAppearance: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    var titleKey: String {
        switch self {
        case .system:
            return "setting_appearance_system"
        case .light:
            return "setting_appearance_light"
        case .dark:
            return "setting_appearance_dark"
        }
    }

    var icon: String {
        switch self {
        case .system:
            return "circle.lefthalf.filled"
        case .light:
            return "sun.max"
        case .dark:
            return "moon"
        }
    }
}
