//
//  RakaatSensorTestTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
private final class FakeSensor: ProximitySensing {
    var isAvailable = true
    private(set) var isRunning = false
    private var onChange: (@MainActor (Bool) -> Void)?

    func start(onChange: @escaping @MainActor (Bool) -> Void) {
        isRunning = true
        self.onChange = onChange
    }

    func stop() {
        isRunning = false
        onChange = nil
    }

    func send(isNear: Bool) {
        onChange?(isNear)
    }
}

@MainActor
final class RakaatSensorTestTests: XCTestCase {
    private var sensor: FakeSensor!
    private var clock: TestClock!
    private var seenCalls = 0

    override func setUp() async throws {
        try await super.setUp()
        sensor = FakeSensor()
        clock = TestClock(Date(timeIntervalSince1970: 3_000_000))
        seenCalls = 0
    }

    override func tearDown() async throws {
        sensor = nil
        clock = nil
        try await super.tearDown()
    }

    private func makeTest() -> RakaatSensorTest {
        RakaatSensorTest(
            sensor: sensor,
            now: { [unowned self] in self.clock.now },
            onSeen: { [unowned self] in self.seenCalls += 1 }
        )
    }

    private func sujood(lasting duration: TimeInterval) {
        sensor.send(isNear: true)
        clock.now += duration
        sensor.send(isNear: false)
        clock.now += 2
    }

    func test_start_should_runSensorAndWait() {
        // Arrange
        let test = makeTest()

        // Act
        test.start()

        // Assert
        XCTAssertTrue(sensor.isRunning)
        XCTAssertTrue(test.isRunning)
        XCTAssertEqual(test.result, .waiting)
        XCTAssertEqual(test.seenCount, 0)
    }

    func test_proximityChanged_should_seeSujoodLongEnoughToCount() {
        // Arrange
        let test = makeTest()
        test.start()

        // Act
        sujood(lasting: RakaatCounter.minimumSujoodDuration + 0.2)

        // Assert
        XCTAssertEqual(test.result, .seen)
        XCTAssertEqual(test.seenCount, 1)
        XCTAssertEqual(seenCalls, 1)
    }

    func test_proximityChanged_should_reportTooShortForQuickPass() {
        // Arrange
        let test = makeTest()
        test.start()

        // Act
        sujood(lasting: 0.3)

        // Assert
        XCTAssertEqual(test.result, .tooShort)
        XCTAssertEqual(test.seenCount, 0)
        XCTAssertEqual(seenCalls, 0)
    }

    func test_proximityChanged_should_notCountUntilFaceMovesAway() {
        // Arrange
        let test = makeTest()
        test.start()

        // Act
        sensor.send(isNear: true)
        clock.now += 5

        // Assert
        XCTAssertEqual(test.result, .waiting)
        XCTAssertEqual(test.seenCount, 0)
    }

    func test_proximityChanged_should_countEachSujood() {
        // Arrange
        let test = makeTest()
        test.start()

        // Act
        sujood(lasting: 2)
        sujood(lasting: 0.2)
        sujood(lasting: 3)

        // Assert
        XCTAssertEqual(test.result, .seen)
        XCTAssertEqual(test.seenCount, 2)
    }

    func test_stop_should_stopSensorAndIgnoreLaterChanges() {
        // Arrange
        let test = makeTest()
        test.start()
        sensor.send(isNear: true)

        // Act
        test.stop()
        clock.now += 2
        test.proximityChanged(isNear: false)

        // Assert
        XCTAssertFalse(sensor.isRunning)
        XCTAssertFalse(test.isRunning)
        XCTAssertEqual(test.seenCount, 0)
    }

    func test_start_should_resetAfterRestart() {
        // Arrange
        let test = makeTest()
        test.start()
        sujood(lasting: 2)
        test.stop()

        // Act
        test.start()

        // Assert
        XCTAssertEqual(test.result, .waiting)
        XCTAssertEqual(test.seenCount, 0)
    }

    func test_start_should_reportMissingSensor() {
        // Arrange
        sensor.isAvailable = false
        let test = makeTest()

        // Act
        test.start()

        // Assert
        XCTAssertFalse(test.isAvailable)
    }
}
