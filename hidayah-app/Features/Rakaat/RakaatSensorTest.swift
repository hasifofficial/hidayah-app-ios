//
//  RakaatSensorTest.swift
//  hidayah-app
//
//  Lets you try a sujood before praying, to find where the phone has to
//  lie for the proximity sensor to see your face. Nothing is counted.
//

import Foundation
import Observation

@MainActor
@Observable
final class RakaatSensorTest {
    enum Result: Equatable {
        /// No sujood tried yet.
        case waiting
        /// The face was near long enough to count as a sujood.
        case seen
        /// Something came near, but too briefly to count.
        case tooShort
    }

    private(set) var result: Result = .waiting
    /// How many sujood the sensor has seen since the test started.
    private(set) var seenCount = 0
    private(set) var isAvailable = true
    private(set) var isRunning = false

    @ObservationIgnored private let sensor: ProximitySensing
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let onSeen: () -> Void
    @ObservationIgnored private var nearStart: Date?

    init(
        sensor: ProximitySensing = DeviceProximitySensor(),
        now: @escaping () -> Date = Date.init,
        onSeen: @escaping () -> Void = { AppHaptics.success() }
    ) {
        self.sensor = sensor
        self.now = now
        self.onSeen = onSeen
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        result = .waiting
        seenCount = 0
        nearStart = nil
        sensor.start { [weak self] isNear in
            self?.proximityChanged(isNear: isNear)
        }
        isAvailable = sensor.isAvailable
    }

    func stop() {
        guard isRunning else { return }
        sensor.stop()
        isRunning = false
        nearStart = nil
    }

    /// Uses the counter's own minimum, so a sujood seen here is one the
    /// counter would count. Flickers aren't merged: a quick test only
    /// needs to show the sensor reaches you.
    func proximityChanged(isNear: Bool) {
        guard isRunning else { return }
        if isNear {
            if nearStart == nil { nearStart = now() }
            return
        }
        guard let start = nearStart else { return }
        nearStart = nil
        if now().timeIntervalSince(start) >= RakaatCounter.minimumSujoodDuration {
            seenCount += 1
            result = .seen
            onSeen()
        } else {
            result = .tooShort
        }
    }
}
