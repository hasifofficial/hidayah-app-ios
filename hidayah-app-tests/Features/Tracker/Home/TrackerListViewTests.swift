//
//  TrackerListViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class TrackerListViewTests: XCTestCase {
    private var calendarOpened = 0
    private var achievementsOpened = 0
    private var levelsOpened = 0
    private var settingsOpened = 0

    private func makeHost(
        _ taskManager: TaskManager,
        size: CGSize = CGSize(width: 402, height: 2400)
    ) -> ViewHost<some View> {
        let host = ViewHost(
            NavigationStack {
                TrackerListView(
                    taskManager: taskManager,
                    onOpenCalendar: { self.calendarOpened += 1 },
                    onOpenAchievements: { self.achievementsOpened += 1 },
                    onOpenLevels: { self.levelsOpened += 1 },
                    onOpenSettings: { self.settingsOpened += 1 }
                )
            },
            size: size
        )
        host.pump(0.6)
        return host
    }

    func test_body_should_showSummaryAndTasksGroupedByCategory() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        taskManager.addTask(name: "Witr", category: .default(.isha))

        // Act
        let host = makeHost(taskManager)

        // Assert
        XCTAssertTrue(host.contains("Today’s Tasks"))
        XCTAssertTrue(host.contains("0/4"))
        XCTAssertTrue(host.contains("0%"))
        XCTAssertTrue(host.contains("Fajr (Dawn Prayer)"))
        XCTAssertTrue(host.contains("0 of 3 completed"))
        XCTAssertTrue(host.contains("Isha (Night Prayer)"))
        XCTAssertTrue(host.contains("0 of 1 completed"))
        XCTAssertTrue(host.contains("Recite Quran"))
        XCTAssertFalse(host.contains("Upon Waking Up"))
    }

    func test_body_should_placeCategoriesInTwoColumns_when_wide() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        taskManager.addTask(name: "Witr", category: .default(.isha))

        // Act
        let host = makeHost(taskManager, size: CGSize(width: 900, height: 1200))
        host.pump(0.6)
        let fajr = host.frame(of: "Fajr (Dawn Prayer)")
        let isha = host.frame(of: "Isha (Night Prayer)")

        // Assert
        XCTAssertEqual(fajr.minY, isha.minY, accuracy: 1)
        XCTAssertGreaterThan(isha.minX, fajr.maxX)
    }

    func test_tappingTask_should_toggleItsCompletion() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)

        // Act
        host.tap("Dhikr")
        host.pump(0.3)

        // Assert
        XCTAssertEqual(taskManager.tasks.filter(\.isCompleted).map(\.name), ["Dhikr"])
        XCTAssertTrue(host.contains("1 of 3 completed"))
        XCTAssertTrue(host.contains("33%"))
        XCTAssertTrue(host.contains("1/3"))
    }

    func test_tappingEdit_should_turnRowsIntoEditLinks() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)

        // Act
        host.tap("Edit")
        host.pump(0.3)
        host.tap("Dhikr")
        host.pump(0.8)

        // Assert
        XCTAssertTrue(host.contains("Edit Task"))
        XCTAssertTrue(host.contains("Delete Task"))
        XCTAssertFalse(taskManager.tasks.contains(where: \.isCompleted))
    }

    func test_editMode_should_showReorderHandles() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)
        let shownBefore = host.contains("Reorder Dhikr")

        // Act
        host.tap("Edit")
        host.pump(0.3)

        // Assert
        XCTAssertFalse(shownBefore)
        XCTAssertTrue(host.contains("Reorder Dhikr"))
    }

    func test_moveActions_should_reorderTasksOnTheCard() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)
        host.tap("Edit")
        host.pump(0.3)

        // Act
        host.performCustomAction("Move Up", on: "Reorder Recite Quran")
        host.pump(0.3)
        host.performCustomAction("Move Down", on: "Reorder Fajr prayer")
        host.pump(0.3)

        // Assert
        XCTAssertEqual(taskManager.tasks.map(\.name), ["Recite Quran", "Fajr prayer", "Dhikr"])
    }

    func test_tappingDone_should_leaveEditMode() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)
        host.tap("Edit")
        host.pump(0.3)

        // Act
        host.tap("Done")
        host.pump(0.3)
        host.tap("Dhikr")

        // Assert
        XCTAssertTrue(host.contains("Edit"))
        XCTAssertEqual(taskManager.tasks.filter(\.isCompleted).map(\.name), ["Dhikr"])
    }

    func test_tappingLevelTile_should_openLevels() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)

        // Act
        host.tap("Level")

        // Assert
        XCTAssertEqual(levelsOpened, 1)
    }

    func test_toolbarButtons_should_openCalendarAchievementsAndSettings() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)
        let labels = ["Calendar", host.trophyLabel, "More"]

        // Act
        for label in labels {
            host.tapButton(label)
        }

        // Assert
        XCTAssertEqual(calendarOpened, 1, "\(host.labels())")
        XCTAssertEqual(achievementsOpened, 1, "\(host.labels())")
        XCTAssertEqual(settingsOpened, 1, "\(host.labels())")
    }

    func test_summaryCard_should_showStreakLevelAndPoints() {
        // Arrange
        let (taskManager, clock, builder) = makeTrackerFixture(
            start: TrackerDayKey.calendar.date(byAdding: .day, value: -2, to: Date())!
        )
        builder.record([3, 3])
        XCTAssertEqual(TrackerDayKey.key(for: clock.now), TrackerDayKey.today())

        // Act
        let host = makeHost(taskManager)

        // Assert
        XCTAssertEqual(taskManager.stats.currentStreak, 2)
        XCTAssertTrue(host.contains("2, Level"), "\(host.labels())")
        XCTAssertTrue(host.contains("160"))
        XCTAssertTrue(host.contains("Streak"))
    }

    func test_addButtons_should_showUnderSummaryCard() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())

        // Act
        let host = makeHost(taskManager)

        // Assert
        let labels = host.labels()
        XCTAssertTrue(labels.contains("Add Task"))
        XCTAssertTrue(labels.contains("Add Category"))
        XCTAssertLessThan(
            labels.firstIndex(of: "Add Task") ?? .max,
            labels.firstIndex(of: "Today’s Tasks") ?? .min
        )
    }

    func test_addTaskButton_should_pushAddTask() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)

        // Act
        host.tapButton("Add Task")
        host.pump(0.8)

        // Assert
        XCTAssertNil(host.controller.presentedViewController)
        XCTAssertTrue(host.contains("Add a New Task"))
    }

    func test_rearrangeButton_should_pushArrangeScreen() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)

        // Act
        host.tapButton("Rearrange")
        host.pump(0.8)

        // Assert
        XCTAssertTrue(host.contains("Drag to change the order of your categories."))
    }

    func test_addCategoryButton_should_pushAddCategory() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture(start: Date())
        let host = makeHost(taskManager)

        // Act
        host.tapButton("Add Category")
        host.pump(0.8)

        // Assert
        XCTAssertNil(host.controller.presentedViewController)
        XCTAssertTrue(host.contains("Create a Category"))
    }
}
