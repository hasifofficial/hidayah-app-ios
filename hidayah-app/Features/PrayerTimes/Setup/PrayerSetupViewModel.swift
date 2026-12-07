//
//  PrayerSetupViewModel.swift
//  hidayah-app
//

import Foundation
import Observation
import UserNotifications

/// The setup for prayer times: whether prayers notify, the azan, how
/// notifications are worded and whether Israk and Dhuha show. A new user
/// chooses the place after, on the Prayer Times screen's own set-up page;
/// someone who already has a place (from 2.0) goes straight to the times.
///
/// Every choice is saved as it is made, so leaving halfway keeps what was
/// chosen; the setup only counts as done once the last step is passed.
@MainActor
@Observable
final class PrayerSetupViewModel {
    enum Step: String, CaseIterable, Identifiable {
        case notifications
        case azan
        case tone
        case shownTimes

        var id: String { rawValue }
    }

    let settings: PrayerSettingsViewModel

    private(set) var step: Step = .notifications
    /// Which way the last step change went, for the slide.
    private(set) var isMovingForward = true
    /// True once the system has said no to notifications.
    private(set) var isNotificationDenied = false
    private(set) var isAskingForNotifications = false

    @ObservationIgnored private let requestNotifications: () async -> Bool

    init(
        settings: PrayerSettingsViewModel,
        requestNotifications: @escaping () async -> Bool = {
            let center = UNUserNotificationCenter.current()
            let granted = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
            if granted == true { return true }
            return await center.notificationSettings().authorizationStatus != .denied
        }
    ) {
        self.settings = settings
        self.requestNotifications = requestNotifications
    }

    private var manager: PrayerTimesManager { settings.manager }

    // MARK: - Steps

    /// The azan and wording only matter when prayers notify.
    var steps: [Step] {
        manager.settings.notificationsEnabled
            ? Step.allCases
            : [.notifications, .shownTimes]
    }

    var stepIndex: Int { steps.firstIndex(of: step) ?? 0 }

    var canGoBack: Bool { stepIndex > 0 }

    var isLastStep: Bool { step == steps.last }

    /// Whether the place is already chosen, so the setup ends at the times
    /// rather than at choosing a place.
    var hasPlace: Bool { manager.hasPlace }

    func goBack() {
        guard canGoBack else { return }
        settings.stopPreview()
        isMovingForward = false
        step = steps[stepIndex - 1]
    }

    /// The next step, or the end of the setup after the last.
    func next() {
        settings.stopPreview()
        guard !isLastStep else {
            manager.update { $0.hasCompletedSetup = true }
            return
        }
        isMovingForward = true
        step = steps[stepIndex + 1]
    }

    // MARK: - Notifications

    var notificationsEnabled: Bool { manager.settings.notificationsEnabled }

    /// Turns prayer notifications on, asking the system first, then moves on
    /// unless the system said no.
    func turnOnNotifications() async {
        guard !isAskingForNotifications else { return }
        isAskingForNotifications = true
        manager.update { $0.notificationsEnabled = true }
        let allowed = await requestNotifications()
        isAskingForNotifications = false
        isNotificationDenied = !allowed
        if allowed { next() }
    }

    func skipNotifications() {
        manager.update { $0.notificationsEnabled = false }
        isNotificationDenied = false
        next()
    }

    /// After the system said no: keeps notifications on for when they are
    /// allowed in Settings, and moves on.
    func continueWithoutAccess() {
        next()
    }

    // MARK: - Tone

    var tone: PrayerMessageTone { manager.settings.messageTone }

    func selectTone(_ tone: PrayerMessageTone) {
        manager.update { $0.messageTone = tone }
    }

    // MARK: - Shown times

    func isShown(_ prayer: Prayer) -> Bool {
        settings.isShown(prayer)
    }

    func setShown(_ shown: Bool, for prayer: Prayer) {
        settings.setShown(shown, for: prayer)
    }

    /// Whether a sunnah time notifies too; only offered while notifications
    /// are on and the time shows.
    func notifies(_ prayer: Prayer) -> Bool {
        settings.notifies(prayer)
    }

    func setNotifies(_ notifies: Bool, for prayer: Prayer) {
        settings.setNotifies(notifies, for: prayer)
    }
}
