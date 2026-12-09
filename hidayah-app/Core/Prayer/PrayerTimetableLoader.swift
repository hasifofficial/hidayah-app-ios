//
//  PrayerTimetableLoader.swift
//  hidayah-app
//

import Foundation

/// Downloads a run of days: the authority's official times where there is
/// one (JAKIM from e-Solat in Malaysia; MUIS in Singapore and Kemenag in
/// Indonesia from the app's server), Aladhan's everywhere else and for
/// anything the official source can't give.
struct PrayerTimetableLoader: Sendable {
    let aladhan: PrayerTimesServiceable
    let eSolat: ESolatServiceable
    var hosted: HostedTimetableServiceable = OfflineHostedTimetableService()

    /// Authorities publish their next year late. With this many official
    /// days in hand the rest can wait for the usual refresh.
    static let enoughOfficialDays = 16

    struct Result {
        let days: [PrayerDay]
        let source: PrayerTimesSource
        let methodName: String?
        /// Aladhan stood in for the official source, so it's worth asking
        /// it again soon.
        let isFallback: Bool
    }

    /// Where official times for a basis come from; nil when there are none,
    /// such as a method chosen outside its country.
    private enum Official {
        case eSolat(zone: String)
        case hosted(HostedTimetable)
    }

    func load(basis: PrayerTimesQuery.Basis, from start: Date, days count: Int) async throws -> Result {
        guard let authority = basis.authority, let official = Self.official(for: basis, authority: authority) else {
            return try await loadAladhan(basis, from: start, days: count, isFallback: false)
        }

        let officialDays = await days(from: official, basis: basis, from: start, count: count)
        guard !officialDays.isEmpty else {
            return try await loadAladhan(basis, from: start, days: count, isFallback: true)
        }

        var days = officialDays
        let isComplete = officialDays.count >= count
        if !isComplete || basis.asrMethod == .hanafi {
            // Aladhan fills the days the official source is missing, and
            // gives the Hanafi Asr, which none of them publish.
            let other = try? await loadAladhan(basis, from: start, days: count, isFallback: false).days
            days = Self.merge(officialDays, with: other ?? [], takingAsr: basis.asrMethod == .hanafi)
        }

        return Result(
            days: days,
            source: authority.source,
            methodName: authority.methodName,
            isFallback: officialDays.count < min(count, Self.enoughOfficialDays)
        )
    }

    private static func official(for basis: PrayerTimesQuery.Basis, authority: PrayerAuthority) -> Official? {
        switch authority {
        case .jakim:
            return basis.jakimZone.map { .eSolat(zone: $0) }
        case .muis:
            // MUIS's timetable is for Singapore alone.
            return PrayerAuthority.coversSingapore(timeZoneID: basis.timeZoneID) ? .hosted(.singapore) : nil
        case .kemenag:
            return basis.kemenagCity.map { .hosted(.indonesia(city: $0)) }
        }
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
            // A custom method is all Aladhan knows JAKIM's angles by, and
            // the authority's own name reads better than Aladhan's.
            methodName: basis.authority?.methodName ?? response.methodName,
            isFallback: isFallback
        )
    }

    private func days(
        from official: Official,
        basis: PrayerTimesQuery.Basis,
        from start: Date,
        count: Int
    ) async -> [PrayerDay] {
        switch official {
        case .eSolat(let zone):
            return await eSolatDays(zone: zone, from: start, days: count)
        case .hosted(let timetable):
            return await hostedDays(timetable, timeZoneID: basis.timeZoneID, from: start, days: count)
        }
    }

    /// Whatever e-Solat has, asked for a year at a time. Empty when it can't
    /// be reached.
    private func eSolatDays(zone: String, from start: Date, days count: Int) async -> [PrayerDay] {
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

    /// The run's days from the server's yearly files. A year that isn't up
    /// is skipped, so the other year's days still count; Aladhan fills the
    /// gap.
    private func hostedDays(
        _ timetable: HostedTimetable,
        timeZoneID: String,
        from start: Date,
        days count: Int
    ) async -> [PrayerDay] {
        var days: [PrayerDay] = []
        for range in Self.rangesByYear(from: start, days: count, timeZoneID: timeZoneID) {
            guard let year = Int(range.start.prefix(4)),
                  let response = try? await hosted.getTimetable(timetable, year: year) else {
                continue
            }
            days += response.days(source: timetable.source).filter {
                $0.dayKey >= range.start && $0.dayKey <= range.end
            }
        }
        return days
    }

    /// The run split at the new year, since e-Solat answers within one year
    /// only and the server keeps a file per year. Dates are "2026-12-01", in
    /// the place's time (Malaysian for e-Solat).
    static func rangesByYear(
        from start: Date,
        days count: Int,
        timeZoneID: String = ESolatResponse.timeZoneID
    ) -> [(start: String, end: String)] {
        let timeZone = TimeZone(identifier: timeZoneID) ?? .current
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

private extension HostedTimetable {
    var source: PrayerTimesSource {
        switch self {
        case .singapore: return .muis
        case .indonesia: return .kemenag
        }
    }
}
