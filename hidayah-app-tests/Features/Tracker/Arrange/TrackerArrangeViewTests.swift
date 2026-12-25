//
//  TrackerArrangeViewTests.swift
//  hidayah-app-tests
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
final class TrackerArrangeViewTests: XCTestCase {
    func test_body_should_listCategoriesInTheirOrder() {
        // Arrange
        let (taskManager, _, _) = makeTrackerFixture()
        taskManager.moveCategories(fromOffsets: [DefaultCategory.allCases.count - 1], toOffset: 0)

        // Act
        let host = ViewHost(NavigationStack { TrackerArrangeView(taskManager: taskManager) })
        host.pump(0.5)

        // Assert
        let labels = host.labels()
        let bedtime = labels.firstIndex { $0.contains("Before Sleeping") }
        let morning = labels.firstIndex { $0.contains("Upon Waking Up") }
        XCTAssertNotNil(bedtime, "\(labels)")
        XCTAssertNotNil(morning, "\(labels)")
        XCTAssertLessThan(bedtime ?? .max, morning ?? .min)
    }
}
