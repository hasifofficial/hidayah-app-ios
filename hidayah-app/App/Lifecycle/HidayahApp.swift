//
//  HidayahApp.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation
import SwiftUI
import BackgroundTasks

@main
struct HidayahApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasLoadedTracker = false
    @AppStorage(
        Storage.StorageKey.appAppearance.rawValue,
        store: Storage.userDefaults
    ) private var appearance = AppAppearance.system

    var body: some Scene {
        WindowGroup {
            RootView(
                surahService: appDelegate.appController.surahService,
                taskManager: appDelegate.appController.taskManager,
                router: appDelegate.appController.router,
                featureFlags: appDelegate.appController.featureFlags,
                prayerManager: appDelegate.appController.prayerManager
            )
            .windowAppearance(appearance)
            .onOpenURL { url in
                appDelegate.appController.deeplinkManager.handleDeepLink(url: url)
            }
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { userActivity in
                guard let url = userActivity.webpageURL else { return }

                appDelegate.appController.deeplinkManager.handleDeepLink(url: url)
            }
            .task {
                guard !hasLoadedTracker else { return }
                hasLoadedTracker = true

                appDelegate.appController.taskManager.loadTasks()
                try? await UNUserNotificationCenter.current().setBadgeCount(0)
                await appDelegate.appController.refreshFlagsAndPrayerTimes()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    PrayerBackgroundRefresh.schedule()
                }
                guard phase == .active, hasLoadedTracker else { return }

                appDelegate.appController.taskManager.loadTasks()
                Task {
                    try? await UNUserNotificationCenter.current().setBadgeCount(0)
                    await appDelegate.appController.refreshFlagsAndPrayerTimes()
                }
            }
        }
        .backgroundTask(.appRefresh(PrayerBackgroundRefresh.identifier)) {
            PrayerBackgroundRefresh.schedule()
            // Location can't be had in the background; the last place
            // is used.
            await PrayerTimesManager.shared.refresh(locating: false)
        }
    }
}

/// Keeps azan notifications coming while the app isn't opened: iOS holds
/// only about ten days' worth, so they are topped up in the background.
enum PrayerBackgroundRefresh {
    /// Also listed in Info.plist's `BGTaskSchedulerPermittedIdentifiers`.
    static let identifier = "com.hasifofficial.simple-quran.prayer-refresh"

    static func schedule(now: Date = Date()) {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = now.addingTimeInterval(12 * 60 * 60)
        // Fails in the simulator and when background refresh is off.
        try? BGTaskScheduler.shared.submit(request)
    }
}
