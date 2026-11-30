//
//  PrayerCountdownText.swift
//  hidayah-app
//

import SwiftUI

/// A clock counting down to `date`, every second. VoiceOver reads it in
/// hours and minutes instead.
struct PrayerCountdownText: View {
    let date: Date
    /// Follows the clock on the same line.
    var suffix = ""

    var body: some View {
        TimelineView(.periodic(from: Self.wholeSecond(.now), by: 1)) { context in
            Text(PrayerCountdown.clock(from: context.date, to: date) + suffix)
                .monospacedDigit()
                .accessibilityLabel(PrayerCountdown.text(from: context.date, to: date) + suffix)
        }
    }

    /// Ticks on the second, so the clock ends as the prayer begins.
    private static func wholeSecond(_ date: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: date.timeIntervalSinceReferenceDate.rounded(.down))
    }
}
