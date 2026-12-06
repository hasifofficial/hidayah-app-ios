//
//  HaidEstimator.swift
//  hidayah-app
//
//  A simple estimate of when the next haid may start, from the cycles she
//  has logged. No ovulation or fertile windows.
//

import Foundation

struct HaidEstimate: Equatable {
    /// The most likely first day.
    let expectedStart: Date
    /// The window shown: a few days either side of `expectedStart`.
    let windowStart: Date
    let windowEnd: Date
    /// Average days from one haid's start to the next.
    let cycleLength: Int
    /// Average length of a haid, in days.
    let periodLength: Int
    /// How many cycles the averages came from.
    let cyclesUsed: Int
}

enum HaidEstimateState: Equatable {
    case available(HaidEstimate)
    /// Fewer haid logged than an estimate needs.
    case needsMorePeriods(remaining: Int)
    /// After nifas, until enough haid are logged again.
    case pausedAfterNifas(remaining: Int)
    case ongoing
    /// The last haid was so long ago that the estimate would mean nothing.
    case stale
}

struct HaidEstimator {
    /// Haid needed before an estimate shows (one full cycle between them).
    static let periodsNeeded = 2
    /// Cycles averaged, newest first.
    static let cyclesAveraged = 6
    /// Cycles outside this are left out: usually a missed log.
    static let plausibleCycleDays = 21...45
    static let narrowMargin = 2
    static let wideMargin = 4
    /// Cycles varying by more than this get the wide margin.
    static let irregularSpreadDays = 7
    /// No estimate once this many cycles have passed with nothing logged.
    static let staleAfterCycles = 3

    let calendar: RamadanCalendar

    func estimate(
        periods: [HaidPeriod],
        rules: HaidRules,
        today: Date
    ) -> HaidEstimateState {
        let sorted = periods.sorted { $0.startDate < $1.startDate }

        if sorted.last?.isOngoing == true {
            return .ongoing
        }

        let lastNifasIndex = sorted.lastIndex { $0.kind == .nifas }
        let haid = sorted[(lastNifasIndex.map { $0 + 1 } ?? 0)...]
            .filter { $0.kind == .haid }

        guard haid.count >= Self.periodsNeeded,
              let last = haid.last,
              let lastEnd = last.endDate else {
            let remaining = Self.periodsNeeded - haid.count
            return lastNifasIndex == nil
                ? .needsMorePeriods(remaining: remaining)
                : .pausedAfterNifas(remaining: remaining)
        }

        let gaps = zip(haid.dropLast(), haid.dropFirst())
            .map { calendar.days(from: $0.startDate, to: $1.startDate) }
            .filter { Self.plausibleCycleDays.contains($0) }
            .suffix(Self.cyclesAveraged)

        guard !gaps.isEmpty else {
            return .needsMorePeriods(remaining: 1)
        }

        let lengths = haid.suffix(Self.cyclesAveraged).compactMap { period in
            period.endDate.map { calendar.days(from: period.startDate, to: $0) + 1 }
        }

        let cycleLength = Self.roundedAverage(Array(gaps))
        let periodLength = Self.roundedAverage(lengths)

        if calendar.days(from: last.startDate, to: today) > cycleLength * Self.staleAfterCycles {
            return .stale
        }

        let spread = (gaps.max() ?? 0) - (gaps.min() ?? 0)
        let margin = spread > Self.irregularSpreadDays ? Self.wideMargin : Self.narrowMargin

        // The next haid can't begin before the minimum clean days have passed.
        let earliest = calendar.addingDays(rules.minPurityDays + 1, to: lastEnd)
        let expected = max(calendar.addingDays(cycleLength, to: last.startDate), earliest)
        let windowStart = max(calendar.addingDays(-margin, to: expected), earliest)

        return .available(
            HaidEstimate(
                expectedStart: expected,
                windowStart: windowStart,
                windowEnd: calendar.addingDays(margin, to: expected),
                cycleLength: cycleLength,
                periodLength: periodLength,
                cyclesUsed: gaps.count
            )
        )
    }

    /// The day an ongoing haid usually ends: its first day plus her average
    /// length, from the finished haid since the last nifas. Nil for nifas,
    /// with no finished haid to go by, or once that day has passed.
    func expectedEnd(
        periods: [HaidPeriod],
        rules: HaidRules,
        today: Date
    ) -> Date? {
        let sorted = periods.sorted { $0.startDate < $1.startDate }
        guard let ongoing = sorted.last, ongoing.isOngoing, ongoing.kind == .haid else {
            return nil
        }

        let lastNifasIndex = sorted.lastIndex { $0.kind == .nifas }
        let lengths = sorted[(lastNifasIndex.map { $0 + 1 } ?? 0)...]
            .filter { $0.kind == .haid }
            .compactMap { period in
                period.endDate.map { calendar.days(from: period.startDate, to: $0) + 1 }
            }
            .suffix(Self.cyclesAveraged)

        guard !lengths.isEmpty else { return nil }

        let length = min(Self.roundedAverage(Array(lengths)), rules.haidMaxDays)
        let end = calendar.addingDays(length - 1, to: ongoing.startDate)
        return end < calendar.startOfDay(today) ? nil : end
    }

    private static func roundedAverage(_ values: [Int]) -> Int {
        guard !values.isEmpty else { return 0 }
        return Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
    }
}
