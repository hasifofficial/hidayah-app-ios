//
//  TrackerTaskDragTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class TrackerTaskDragTests: XCTestCase {
    private let a = UUID()
    private let b = UUID()
    private let c = UUID()

    /// Rows of 40, 80 and 40 points, 2 apart: tops at 0, 42 and 124.
    private func makeSUT(dragging id: UUID) throws -> TrackerTaskDrag {
        try XCTUnwrap(
            TrackerTaskDrag(taskID: id, order: [a, b, c], heights: [a: 40, b: 80, c: 40], spacing: 2)
        )
    }

    func test_move_should_keepOrderUntilHalfTheNeighbourIsCovered() throws {
        // Arrange
        var sut = try makeSUT(dragging: a)

        // Act
        sut.move(by: 41)

        // Assert
        XCTAssertEqual(sut.order, [a, b, c])
        XCTAssertEqual(sut.offset, 41)
    }

    func test_move_should_swapAndKeepTheRowUnderTheFinger() throws {
        // Arrange
        var sut = try makeSUT(dragging: a)

        // Act
        sut.move(by: 43)

        // Assert
        XCTAssertEqual(sut.order, [b, a, c])
        // Its new place is 82 points down, so it is drawn 39 above it.
        XCTAssertEqual(sut.offset, -39)
    }

    func test_move_should_passSeveralRowsInOneStep() throws {
        // Arrange
        var sut = try makeSUT(dragging: c)

        // Act
        sut.move(by: -200)

        // Assert
        XCTAssertEqual(sut.order, [c, a, b])
    }

    func test_move_should_returnToTheStart() throws {
        // Arrange
        var sut = try makeSUT(dragging: a)
        sut.move(by: 200)

        // Act
        sut.move(by: 0)

        // Assert
        XCTAssertEqual(sut.order, [a, b, c])
        XCTAssertEqual(sut.offset, 0)
    }

    func test_init_should_failForAnUnknownTask() {
        // Arrange
        let unknown = UUID()

        // Act
        let sut = TrackerTaskDrag(taskID: unknown, order: [a], heights: [:], spacing: 2)

        // Assert
        XCTAssertNil(sut)
    }
}
