//
//  DeviceID.swift
//  hidayah-app
//

import UIKit

/// This phone's ID for the Experiments Portal, so a flag's targeting rules
/// can whitelist testers' phones. It's Apple's ID for this developer's apps
/// on this phone: it is not shared with other companies' apps, and changes
/// only when every app from this developer is deleted from the phone.
/// Shown in Settings > Developer, to copy into a whitelist.
enum DeviceID {
    /// Nil only for a moment after a restart, before the phone is unlocked.
    @MainActor
    static var current: String? {
        UIDevice.current.identifierForVendor?.uuidString.lowercased()
    }
}

/// The hidden Developer section in Settings: always shown in Debug builds;
/// in Release builds, tapping the version 10 times shows or hides it.
enum DeveloperMode {
    static let tapsToToggle = 10
    /// Taps further apart than this start the count again.
    static let maxTapGap: TimeInterval = 1.5

    static var isAlwaysOn: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
}
