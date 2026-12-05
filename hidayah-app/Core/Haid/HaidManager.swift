//
//  HaidManager.swift
//  hidayah-app
//

import Foundation

/// The Haid & Nifas domain facade: the periods she logs, the notices and
/// next-haid estimate that follow from them, the ghusl reminder, and the
/// offer to add Ramadan days to the Qada ledger.
///
/// Everything stays on the device. Nothing here is logged or reported.
@MainActor
@Observable
final class HaidManager {
    static let shared = HaidManager()

    enum StartResult: Equatable {
        case started
        case alreadyOngoing
        case inFuture
        case overlapsPeriod
    }

    enum EndResult: Equatable {
        case ended
        case nothingOngoing
        case beforeStart
        case inFuture
    }

    enum SaveResult: Equatable {
        case saved
        case notFound
        case endBeforeStart
        case inFuture
        case overlapsPeriod
    }

    /// Oldest first.
    private(set) var periods: [HaidPeriod] = []
    private(set) var madhab: Madhab
    /// Whether she has turned Haid & Nifas on in Settings. Off by default,
    /// so nobody sees it unless they choose to.
    private(set) var isTrackingEnabled: Bool
    /// Whether she has been through the first-time setup (chosen a madhab).
    private(set) var hasCompletedSetup: Bool

    let calendar: RamadanCalendar
    private let store: HidayahStore
    private let qada: QadaFastingManager
    private let now: () -> Date

    init(
        store: HidayahStore = .shared,
        qada: QadaFastingManager = .shared,
        calendar: RamadanCalendar = RamadanCalendar(),
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.qada = qada
        self.calendar = calendar
        self.now = now
        let savedMadhab = (Storage.load(key: .haidMadhab) as? String)
            .flatMap(Madhab.init(rawValue:))
        madhab = savedMadhab ?? .default
        hasCompletedSetup = savedMadhab != nil
        isTrackingEnabled = Storage.load(key: .haidTrackingEnabled) as? Bool ?? false
        reload()
    }

    func reload() {
        store.reconnectIfNeeded()
        periods = store.loadHaidPeriods()
    }

    // MARK: - Settings

    /// Also completes the first-time setup.
    func setMadhab(_ madhab: Madhab) {
        self.madhab = madhab
        hasCompletedSetup = true
        Storage.save(.haidMadhab, madhab.rawValue)
    }

    /// Shows or hides Haid & Nifas. Turning it off keeps every period.
    func setTrackingEnabled(_ isEnabled: Bool) {
        isTrackingEnabled = isEnabled
        Storage.save(.haidTrackingEnabled, isEnabled)
    }

    var rules: HaidRules {
        HaidRules.rules(for: madhab)
    }

    // MARK: - Reading

    var today: Date {
        calendar.startOfDay(now())
    }

    var ongoingPeriod: HaidPeriod? {
        periods.last { $0.isOngoing }
    }

    /// The period covering `date`, if any. An ongoing period runs to today.
    func period(on date: Date) -> HaidPeriod? {
        let day = calendar.startOfDay(date)
        return periods.first { $0.startDate <= day && day <= lastDay(of: $0) }
    }

    /// Days of bleeding, counting the first and last day.
    func lengthInDays(of period: HaidPeriod) -> Int {
        calendar.days(from: period.startDate, to: lastDay(of: period)) + 1
    }

    func notices(for period: HaidPeriod) -> [HaidNotice] {
        let previous = periods.last { $0.startDate < period.startDate && $0.id != period.id }
        let cleanDays = previous?.endDate.map {
            calendar.days(from: $0, to: period.startDate) - 1
        }

        return rules.notices(
            for: period,
            lengthInDays: lengthInDays(of: period),
            cleanDaysSincePrevious: cleanDays,
            previousKind: previous?.kind
        )
    }

    /// When the ongoing haid usually ends, from her past lengths.
    var expectedEnd: Date? {
        HaidEstimator(calendar: calendar).expectedEnd(
            periods: periods,
            rules: rules,
            today: today
        )
    }

    var estimate: HaidEstimateState {
        HaidEstimator(calendar: calendar).estimate(
            periods: periods,
            rules: rules,
            today: today
        )
    }

    // MARK: - Logging

    /// Starts a period on `date` (today unless she is logging late).
    @discardableResult
    func start(_ kind: BleedingKind, on date: Date) -> StartResult {
        let day = calendar.startOfDay(date)

        guard day <= today else { return .inFuture }
        guard ongoingPeriod == nil else { return .alreadyOngoing }
        guard !overlapsAny(start: day, end: today, excluding: nil) else {
            return .overlapsPeriod
        }

        store.saveHaidPeriod(HaidPeriod(kind: kind, startDate: day))
        reload()
        return .started
    }

    /// Ends the ongoing period with `date` as its last day of bleeding.
    @discardableResult
    func end(on date: Date) -> EndResult {
        guard var period = ongoingPeriod else { return .nothingOngoing }
        let day = calendar.startOfDay(date)

        guard day <= today else { return .inFuture }
        guard day >= period.startDate else { return .beforeStart }

        period.endDate = day
        // Logged more than a day late: ghusl is long done.
        period.isGhuslAcknowledged = calendar.days(from: day, to: today) > 1
        store.saveHaidPeriod(period)
        reload()
        return .ended
    }

    /// The latest period, when it has ended but bleeding could still come
    /// back as part of it (today is within the madhab maximum).
    var reopenablePeriod: HaidPeriod? {
        guard let latest = periods.last, !latest.isOngoing else { return nil }
        let daysSinceStart = calendar.days(from: latest.startDate, to: today)
        return daysSinceStart < rules.maxDays(for: latest.kind) ? latest : nil
    }

    /// "Bleeding came back": makes the latest period ongoing again.
    @discardableResult
    func reopenLatest() -> Bool {
        guard var period = reopenablePeriod else { return false }
        period.endDate = nil
        period.isGhuslAcknowledged = false
        store.saveHaidPeriod(period)
        reload()
        return true
    }

    /// Logs a whole period at once, such as one from last month. An ongoing
    /// one (no end) must be the latest.
    @discardableResult
    func add(_ period: HaidPeriod) -> SaveResult {
        guard let result = validated(period) else {
            store.saveHaidPeriod(normalised(period))
            reload()
            return .saved
        }
        return result
    }

    /// Saves an edited period.
    @discardableResult
    func save(_ period: HaidPeriod) -> SaveResult {
        guard periods.contains(where: { $0.id == period.id }) else { return .notFound }

        if let result = validated(period) {
            return result
        }
        store.saveHaidPeriod(normalised(period))
        reload()
        return .saved
    }

    /// Only call this from an explicit, confirmed user action.
    func delete(id: UUID) {
        store.deleteHaidPeriod(id: id)
        reload()
    }

    // MARK: - Ghusl

    /// The latest period, once it has ended and until she dismisses the
    /// ghusl reminder.
    var ghuslReminderPeriod: HaidPeriod? {
        guard let latest = periods.last,
              !latest.isOngoing,
              !latest.isGhuslAcknowledged else { return nil }
        return latest
    }

    func acknowledgeGhusl() {
        guard var period = ghuslReminderPeriod else { return }
        period.isGhuslAcknowledged = true
        store.saveHaidPeriod(period)
        reload()
    }

    // MARK: - Qada

    /// Ramadan days inside `period`, per Hijri year.
    func ramadanOverlaps(for period: HaidPeriod) -> [RamadanOverlap] {
        var counts: [Int: Int] = [:]
        let length = lengthInDays(of: period)

        for offset in 0..<length {
            let day = calendar.addingDays(offset, to: period.startDate)
            if let year = calendar.ramadanYear(of: day) {
                counts[year, default: 0] += 1
            }
        }

        return counts.keys.sorted().map {
            RamadanOverlap(hijriYear: $0, days: counts[$0] ?? 0)
        }
    }

    /// Ramadans she hasn't answered yet, once the period has ended or that
    /// Ramadan is over.
    var qadaOffers: [HaidQadaOffer] {
        let currentRamadan = calendar.ramadanYear(of: today)

        return periods.flatMap { period in
            ramadanOverlaps(for: period)
                .filter { overlap in
                    !period.qadaResolvedYears.contains(overlap.hijriYear)
                        && (!period.isOngoing || overlap.hijriYear != currentRamadan)
                }
                .map {
                    HaidQadaOffer(
                        periodID: period.id,
                        kind: period.kind,
                        hijriYear: $0.hijriYear,
                        days: $0.days
                    )
                }
        }
    }

    /// Adds `days` to that Ramadan's days owed (capped at 30 by the ledger)
    /// and stops offering it.
    func addToQada(_ offer: HaidQadaOffer, days: Int) {
        qada.reload()
        let owed = qada.ledger.year(offer.hijriYear)?.owedDays ?? 0
        qada.setOwedDays(owed + max(days, 0), for: offer.hijriYear)
        resolve(offer)
    }

    func skipQadaOffer(_ offer: HaidQadaOffer) {
        resolve(offer)
    }

    // MARK: - Helpers

    private func normalised(_ period: HaidPeriod) -> HaidPeriod {
        var copy = period
        copy.startDate = calendar.startOfDay(period.startDate)
        copy.endDate = period.endDate.map { calendar.startOfDay($0) }
        return copy
    }

    /// Why `period` can't be saved, or nil when it can.
    private func validated(_ period: HaidPeriod) -> SaveResult? {
        let period = normalised(period)
        let end = period.endDate ?? today

        guard period.startDate <= today, end <= today else { return .inFuture }
        guard period.startDate <= end else { return .endBeforeStart }
        guard !overlapsAny(start: period.startDate, end: end, excluding: period.id) else {
            return .overlapsPeriod
        }
        return nil
    }

    private func lastDay(of period: HaidPeriod) -> Date {
        period.endDate ?? max(today, period.startDate)
    }

    private func overlapsAny(start: Date, end: Date, excluding id: UUID?) -> Bool {
        periods.contains { other in
            other.id != id
                && other.startDate <= end
                && start <= lastDay(of: other)
        }
    }

    private func resolve(_ offer: HaidQadaOffer) {
        guard var period = periods.first(where: { $0.id == offer.periodID }) else { return }
        if !period.qadaResolvedYears.contains(offer.hijriYear) {
            period.qadaResolvedYears.append(offer.hijriYear)
        }
        store.saveHaidPeriod(period)
        reload()
    }
}
