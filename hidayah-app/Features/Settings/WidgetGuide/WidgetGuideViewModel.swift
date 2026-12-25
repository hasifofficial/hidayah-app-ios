//
//  WidgetGuideViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

enum WidgetGuideKind: String, CaseIterable, Identifiable {
    case tracker
    case quickSurahs
    case prayer

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .tracker:
            return "widget_guide_tracker_title"
        case .quickSurahs:
            return "widget_guide_quick_title"
        case .prayer:
            return "widget_guide_prayer_title"
        }
    }

    var bodyKey: String {
        switch self {
        case .tracker:
            return "widget_guide_tracker_body"
        case .quickSurahs:
            return "widget_guide_quick_body"
        case .prayer:
            return "widget_guide_prayer_body"
        }
    }

    var illustration: String {
        switch self {
        case .tracker:
            return AppFeature.tracker.illustration
        case .quickSurahs:
            return Illustration.quranClosed
        case .prayer:
            return AppFeature.prayer.illustration
        }
    }
}

struct WidgetGuideSurah: Identifiable {
    let number: Int
    let name: String
    let arabic: String

    var id: Int { number }
}

@MainActor
@Observable
final class WidgetGuideViewModel {
    var selectedWidget: WidgetGuideKind = .tracker

    let quickSurahs = [
        WidgetGuideSurah(number: 18, name: "Al-Kahf", arabic: "الكهف"),
        WidgetGuideSurah(number: 32, name: "As-Sajda", arabic: "السجدة"),
        WidgetGuideSurah(number: 36, name: "Yaseen", arabic: "يس")
    ]

    @ObservationIgnored
    private let taskManager: TaskManager

    /// The times in the prayer widget's preview.
    let prayerSchedule: PrayerSchedule

    init(
        taskManager: TaskManager,
        prayerSchedule: PrayerSchedule? = nil,
        now: Date = Date()
    ) {
        self.taskManager = taskManager
        if let prayerSchedule, prayerSchedule.day(at: now) != nil, prayerSchedule.next(after: now) != nil {
            self.prayerSchedule = prayerSchedule
        } else {
            self.prayerSchedule = .sample(on: now)
        }
    }

    func kinds(for availability: FeatureAvailability) -> [WidgetGuideKind] {
        WidgetGuideKind.allCases.filter { $0 != .prayer || availability.isEnabled(.prayer) }
    }

    var completedCount: Int {
        taskManager.tasks.filter(\.isCompleted).count
    }

    var totalCount: Int {
        taskManager.tasks.count
    }

    var todayProgress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var upcomingTasks: [TaskDetails] {
        taskManager.orderedTasks
            .filter { !$0.isCompleted }
            .prefix(3)
            .map { $0 }
    }

    func select(_ kind: WidgetGuideKind) {
        selectedWidget = kind
    }
}
