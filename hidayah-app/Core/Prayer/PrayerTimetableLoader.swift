//
//  PrayerTimetableLoader.swift
//  hidayah-app
//

import Foundation

/// Where a timetable came from.
enum PrayerTimesSource: String, Codable, Sendable {
    case aladhan
    /// JAKIM's official times.
    case eSolat
}

/// Downloads a run of days: JAKIM's official times from e-Solat in Malaysia,
/// Aladhan's everywhere else and for anything e-Solat can't give.
struct PrayerTimetableLoader: Sendable {
    let aladhan: PrayerTimesServiceable
    let eSolat: ESolatServiceable

    /// JAKIM publishes some zones' next year late. With this many official
    /// days in hand the rest can wait for the usual refresh.
    static let enoughOfficialDays = 16

    struct Result {
        let days: [PrayerDay]
        let source: PrayerTimesSource
        let methodName: String?
        /// Aladhan stood in for e-Solat, so it's worth asking e-Solat again
        /// soon.
        let isFallback: Bool
    }

    func load(basis: PrayerTimesQuery.Basis, from start: Date, days count: Int) async throws -> Result {
        guard basis.usesJAKIM, let zone = basis.jakimZone else {
            return try await loadAladhan(basis, from: start, days: count, isFallback: false)
        }

        let official = await officialDays(zone: zone, from: start, days: count)
        guard !official.isEmpty else {
            return try await loadAladhan(basis, from: start, days: count, isFallback: true)
        }

        var days = official
        let isComplete = official.count >= count
        if !isComplete || basis.asrMethod == .hanafi {
            // Aladhan fills the days e-Solat is missing, and gives the
            // Hanafi Asr, which JAKIM doesn't publish.
            let other = try? await loadAladhan(basis, from: start, days: count, isFallback: false).days
            days = Self.merge(official, with: other ?? [], takingAsr: basis.asrMethod == .hanafi)
        }

        return Result(
            days: days,
            source: .eSolat,
            methodName: PrayerCalculationMethod.name(forID: PrayerCalculationMethod.jakimID),
            isFallback: official.count < min(count, Self.enoughOfficialDays)
        )
    }

    private func loadAladhan(
        _ basis: PrayerTimesQuery.Basis,
        from start: Date,
        days count: Int,
        isFallback: Bool
    ) async throws -> Result {
        let response = try await aladhan.getCalendar(
            PrayerTimesQuery(basis: basis, from: start, days: count)
        )
        guard response.data?.isEmpty == false else { throw RequestError.decode }

        return Result(
            days: response.days,
            source: .aladhan,
            // A custom method is all Aladhan knows JAKIM's angles by.
            methodName: basis.usesJAKIM
                ? PrayerCalculationMethod.name(forID: PrayerCalculationMethod.jakimID)
                : response.methodName,
            isFallback: isFallback
        )
    }

    /// Whatever e-Solat has, asked for a year at a time. Empty when it can't
    /// be reached.
    private func officialDays(zone: String, from start: Date, days count: Int) async -> [PrayerDay] {
        var days: [PrayerDay] = []
        for range in Self.rangesByYear(from: start, days: count) {
            guard let response = try? await eSolat.getPrayerTimes(
                zone: zone,
                startDate: range.start,
                endDate: range.end
            ) else {
                break
            }
            days += response.days
        }
        return days
    }

    /// The run split at the new year, since e-Solat answers within one year
    /// only. Dates are "2026-12-01", in Malaysian time.
    static func rangesByYear(from start: Date, days count: Int) -> [(start: String, end: String)] {
        let timeZone = TimeZone(identifier: ESolatResponse.timeZoneID) ?? .current
        let calendar = PrayerSchedule.calendar(in: timeZone)
        let keys = (0..<count).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: start)
                .map { PrayerSchedule.dayKey(for: $0, in: timeZone) }
        }

        var ranges: [(start: String, end: String)] = []
        for key in keys {
            if let last = ranges.last, last.start.prefix(4) == key.prefix(4) {
                ranges[ranges.count - 1].end = key
            } else {
                ranges.append((key, key))
            }
        }
        return ranges
    }

    private static func merge(
        _ official: [PrayerDay],
        with other: [PrayerDay],
        takingAsr: Bool
    ) -> [PrayerDay] {
        var byKey = Dictionary(other.map { ($0.dayKey, $0) }, uniquingKeysWith: { first, _ in first })
        for day in official {
            var day = day
            if takingAsr, let asr = byKey[day.dayKey]?.asr {
                day.asr = asr
            }
            byKey[day.dayKey] = day
        }
        return byKey.values.sorted { $0.dayKey < $1.dayKey }
    }
}
