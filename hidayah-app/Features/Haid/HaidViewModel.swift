//
//  HaidViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

/// State and wording for the Haid & Nifas screen. The periods themselves
/// live in `HaidManager`.
@MainActor
@Observable
final class HaidViewModel {
    /// A screen pushed over the Haid & Nifas screen.
    enum Destination: Hashable, Identifiable {
        /// Pick the day a period started, with this kind chosen first.
        case start(BleedingKind)
        /// Pick the last day of the ongoing period.
        case end
        /// Log a whole past period, starting on the given day.
        case add(startDate: Date)
        case edit(UUID)

        var id: String {
            switch self {
            case .start(let kind): return "start-\(kind.rawValue)"
            case .end: return "end"
            case .add(let date): return "add-\(date.timeIntervalSince1970)"
            case .edit(let id): return "edit-\(id.uuidString)"
            }
        }
    }

    /// The card at the top: what is happening now.
    struct Status: Equatable {
        let kind: BleedingKind?
        let title: String
        let detail: String
        /// For an ongoing haid: when it usually ends, if her past lengths
        /// say.
        var expectedEnd: String? = nil
        /// For nifas: how far through the madhab maximum it is.
        let progress: Double?
    }

    struct EstimateCard: Equatable {
        let title: String
        /// The window, or a message when there's no estimate yet.
        let headline: String?
        let countdown: String?
        /// Why there is no estimate yet. Nil once there is one: the stats
        /// card shows what it comes from.
        let detail: String?
        let mayFallInRamadan: Bool
        /// Whether the window has passed with no haid logged.
        var isLate = false
    }

    /// Her cycle in numbers.
    struct StatsCard: Equatable {
        struct Tile: Equatable, Identifiable {
            let label: String
            let value: String
            var id: String { label }
        }

        let tiles: [Tile]
        let footnote: String
    }

    struct HistoryRow: Identifiable, Equatable {
        let id: UUID
        let kind: BleedingKind
        let title: String
        let detail: String
        let hasNotice: Bool
    }

    var destination: Destination?
    var isSetupPresented = false
    /// A period waiting for her to confirm deleting it.
    var periodPendingDeletion: HaidPeriod?
    /// Days she has chosen for each Qada offer, by offer ID.
    private var qadaDayChoices: [String: Int] = [:]

    let manager: HaidManager
    /// Whether Qada Fasting is shown. The offers are hidden while it isn't,
    /// so days never go to a screen she can't open.
    private let isQadaAvailable: @MainActor () -> Bool

    private let dateFormatter: DateFormatter
    private let shortDateFormatter: DateFormatter
    private let hijriFormatter: DateFormatter

    init(
        manager: HaidManager = .shared,
        isQadaAvailable: @escaping @MainActor () -> Bool = { FeatureFlags.shared.isEnabled(.qada) }
    ) {
        self.manager = manager
        self.isQadaAvailable = isQadaAvailable

        let timeZone = manager.calendar.timeZone
        dateFormatter = Self.formatter("EEE d MMM", timeZone: timeZone)
        shortDateFormatter = Self.formatter("d MMM", timeZone: timeZone)
        hijriFormatter = Self.formatter(
            "d MMMM y",
            timeZone: timeZone,
            calendar: Calendar(identifier: .islamicUmmAlQura)
        )
    }

    func onAppear() {
        manager.reload()
        if !manager.hasCompletedSetup {
            isSetupPresented = true
        }
    }

    // MARK: - Setup

    var madhab: Madhab {
        manager.madhab
    }

    func completeSetup(madhab: Madhab) {
        manager.setMadhab(madhab)
        isSetupPresented = false
    }

    var privacyFooter: String {
        String(
            format: NSLocalizedString("haid_privacy_footer", comment: ""),
            madhab.displayName
        )
    }

    // MARK: - Status

    var ongoingPeriod: HaidPeriod? {
        manager.ongoingPeriod
    }

    var isOngoing: Bool {
        ongoingPeriod != nil
    }

    var status: Status {
        guard let period = ongoingPeriod else {
            return Status(
                kind: nil,
                title: NSLocalizedString("haid_status_none", comment: ""),
                detail: NSLocalizedString("haid_status_none_detail", comment: ""),
                progress: nil
            )
        }

        let day = manager.lengthInDays(of: period)
        let started = String(
            format: NSLocalizedString("haid_status_started", comment: ""),
            dateFormatter.string(from: period.startDate),
            hijriFormatter.string(from: period.startDate)
        )

        switch period.kind {
        case .haid:
            return Status(
                kind: .haid,
                title: String(format: NSLocalizedString("haid_status_haid_day", comment: ""), day),
                detail: started,
                expectedEnd: expectedEndText,
                progress: nil
            )
        case .nifas:
            let maxDays = manager.rules.nifasMaxDays
            return Status(
                kind: .nifas,
                title: String(
                    format: NSLocalizedString("haid_status_nifas_day", comment: ""),
                    day,
                    maxDays
                ),
                detail: started,
                progress: min(Double(day) / Double(maxDays), 1)
            )
        }
    }

    private var expectedEndText: String? {
        guard let end = manager.expectedEnd else { return nil }
        if end == today {
            return NSLocalizedString("haid_status_expected_end_today", comment: "")
        }
        return String(
            format: NSLocalizedString("haid_status_expected_end", comment: ""),
            dateFormatter.string(from: end)
        )
    }

    /// Shown while a period is ongoing.
    var guidance: String? {
        guard let period = ongoingPeriod else { return nil }
        return NSLocalizedString(
            period.kind == .nifas ? "haid_guidance_nifas" : "haid_guidance_haid",
            comment: ""
        )
    }

    /// "Bleeding came back" shows while the latest period could still be
    /// reopened.
    var canReopen: Bool {
        manager.reopenablePeriod != nil
    }

    func reopen() {
        manager.reopenLatest()
    }

    /// Notices about the ongoing period, or the latest one.
    var currentNotices: [String] {
        guard let period = ongoingPeriod ?? manager.periods.last else { return [] }
        return manager.notices(for: period).map(noticeText)
    }

    // MARK: - Logging

    var today: Date {
        manager.today
    }

    /// Starts a period. Returns an error to show, or nil once started.
    func start(_ kind: BleedingKind, on date: Date) -> String? {
        switch manager.start(kind, on: date) {
        case .started:
            AppHaptics.success()
            return nil
        case .alreadyOngoing:
            return NSLocalizedString("haid_error_already_ongoing", comment: "")
        case .inFuture:
            return NSLocalizedString("haid_error_future", comment: "")
        case .overlapsPeriod:
            return NSLocalizedString("haid_error_overlap", comment: "")
        }
    }

    /// Ends the ongoing period. Returns an error to show, or nil once ended.
    func end(on date: Date) -> String? {
        switch manager.end(on: date) {
        case .ended:
            AppHaptics.success()
            return nil
        case .nothingOngoing:
            return NSLocalizedString("haid_error_nothing_ongoing", comment: "")
        case .beforeStart:
            return NSLocalizedString("haid_error_end_before_start", comment: "")
        case .inFuture:
            return NSLocalizedString("haid_error_future", comment: "")
        }
    }

    /// Adds a whole period, or saves an edited one. Returns an error to
    /// show, or nil once saved.
    func save(_ period: HaidPeriod, isNew: Bool) -> String? {
        let result = isNew ? manager.add(period) : manager.save(period)
        return Self.errorText(for: result)
    }

    func period(id: UUID) -> HaidPeriod? {
        manager.periods.first { $0.id == id }
    }

    /// Whether a period starting on `startDate` may be left ongoing: only
    /// when nothing else is ongoing or starts after it.
    func canBeOngoing(periodID: UUID?, startDate: Date) -> Bool {
        let start = manager.calendar.startOfDay(startDate)
        return !manager.periods.contains { other in
            other.id != periodID && (other.isOngoing || other.startDate > start)
        }
    }

    func confirmDeletion() {
        guard let period = periodPendingDeletion else { return }
        manager.delete(id: period.id)
        periodPendingDeletion = nil
    }

    // MARK: - Ghusl

    var showsGhuslReminder: Bool {
        manager.ghuslReminderPeriod != nil
    }

    /// The line above the ghusl reminder: which period has just ended.
    var ghuslReason: String? {
        manager.ghuslReminderPeriod.map {
            NSLocalizedString(
                $0.kind == .nifas ? "haid_ghusl_reason_nifas" : "haid_ghusl_reason_haid",
                comment: ""
            )
        }
    }

    func acknowledgeGhusl() {
        manager.acknowledgeGhusl()
    }

    // MARK: - Qada

    var qadaOffers: [HaidQadaOffer] {
        isQadaAvailable() ? manager.qadaOffers : []
    }

    func qadaDays(for offer: HaidQadaOffer) -> Int {
        qadaDayChoices[offer.id] ?? offer.days
    }

    func setQadaDays(_ days: Int, for offer: HaidQadaOffer) {
        qadaDayChoices[offer.id] = min(max(days, 1), QadaYear.maxOwedDays)
    }

    func qadaOfferMessage(_ offer: HaidQadaOffer) -> String {
        String(
            format: NSLocalizedString(
                offer.kind == .nifas ? "haid_qada_message_nifas" : "haid_qada_message_haid",
                comment: ""
            ),
            offer.hijriYear
        )
    }

    func qadaDaysText(for offer: HaidQadaOffer) -> String {
        Self.daysText(qadaDays(for: offer))
    }

    func addToQada(_ offer: HaidQadaOffer) {
        manager.addToQada(offer, days: qadaDays(for: offer))
        qadaDayChoices[offer.id] = nil
        AppHaptics.success()
    }

    func skipQadaOffer(_ offer: HaidQadaOffer) {
        manager.skipQadaOffer(offer)
        qadaDayChoices[offer.id] = nil
    }

    // MARK: - Estimate

    /// The next-haid card. Hidden while a period is ongoing and when the
    /// data is too old to mean anything.
    var estimateCard: EstimateCard? {
        let title = NSLocalizedString("haid_estimate_title", comment: "")

        switch manager.estimate {
        case .ongoing, .stale:
            return nil
        case .needsMorePeriods(let remaining):
            return EstimateCard(
                title: title,
                headline: nil,
                countdown: nil,
                detail: String(
                    format: NSLocalizedString(
                        remaining == 1 ? "haid_estimate_needs_one" : "haid_estimate_needs_more",
                        comment: ""
                    ),
                    remaining
                ),
                mayFallInRamadan: false
            )
        case .pausedAfterNifas:
            return EstimateCard(
                title: title,
                headline: nil,
                countdown: nil,
                detail: NSLocalizedString("haid_estimate_paused_nifas", comment: ""),
                mayFallInRamadan: false
            )
        case .available(let estimate):
            return EstimateCard(
                title: title,
                headline: "\(shortDateFormatter.string(from: estimate.windowStart)) – \(shortDateFormatter.string(from: estimate.windowEnd))",
                countdown: countdownText(to: estimate),
                detail: nil,
                mayFallInRamadan: windowTouchesRamadan(estimate),
                isLate: estimate.daysLate > 0
            )
        }
    }

    /// Averages and range of her cycles. Hidden until a full cycle is logged.
    var statsCard: StatsCard? {
        guard let stats = manager.cycleStats else { return nil }

        var tiles = [
            StatsCard.Tile(
                label: NSLocalizedString("haid_stats_cycle_length", comment: ""),
                value: Self.daysText(stats.cycleLength)
            ),
            StatsCard.Tile(
                label: NSLocalizedString("haid_stats_period_length", comment: ""),
                value: Self.daysText(stats.periodLength)
            )
        ]

        // A range and regularity need at least two cycles to compare.
        if stats.cyclesUsed >= 2 {
            tiles.append(
                StatsCard.Tile(
                    label: NSLocalizedString("haid_stats_range", comment: ""),
                    value: String(
                        format: NSLocalizedString("haid_stats_range_value", comment: ""),
                        stats.shortestCycle,
                        stats.longestCycle
                    )
                )
            )
            tiles.append(
                StatsCard.Tile(
                    label: NSLocalizedString("haid_stats_regularity", comment: ""),
                    value: NSLocalizedString(
                        stats.isIrregular ? "haid_stats_irregular" : "haid_stats_regular",
                        comment: ""
                    )
                )
            )
        }

        return StatsCard(
            tiles: tiles,
            footnote: String(
                format: NSLocalizedString(
                    stats.cyclesUsed == 1 ? "haid_stats_footnote_one" : "haid_stats_footnote",
                    comment: ""
                ),
                stats.cyclesUsed
            )
        )
    }

    private func countdownText(to estimate: HaidEstimate) -> String {
        if estimate.daysLate > 0 {
            return String(
                format: NSLocalizedString(
                    estimate.daysLate == 1 ? "haid_estimate_late_one" : "haid_estimate_late",
                    comment: ""
                ),
                estimate.daysLate
            )
        }

        let calendar = manager.calendar
        let toStart = calendar.days(from: today, to: estimate.windowStart)

        if toStart > 1 {
            return String(format: NSLocalizedString("haid_estimate_in_days", comment: ""), toStart)
        }
        if toStart == 1 {
            return NSLocalizedString("haid_estimate_tomorrow", comment: "")
        }
        return NSLocalizedString("haid_estimate_now", comment: "")
    }

    private func windowTouchesRamadan(_ estimate: HaidEstimate) -> Bool {
        let calendar = manager.calendar
        let length = calendar.days(from: estimate.windowStart, to: estimate.windowEnd)
        return (0...max(length, 0)).contains { offset in
            calendar.ramadanYear(of: calendar.addingDays(offset, to: estimate.windowStart)) != nil
        }
    }

    // MARK: - History

    /// Every period, newest first.
    var history: [HistoryRow] {
        manager.periods.reversed().map { period in
            let length = manager.lengthInDays(of: period)
            let start = shortDateFormatter.string(from: period.startDate)
            let title: String
            if let end = period.endDate {
                title = "\(start) – \(shortDateFormatter.string(from: end))"
            } else {
                title = String(format: NSLocalizedString("haid_history_ongoing", comment: ""), start)
            }

            return HistoryRow(
                id: period.id,
                kind: period.kind,
                title: title,
                detail: "\(Self.kindName(period.kind)) · \(Self.daysText(length))",
                hasNotice: !manager.notices(for: period).isEmpty
            )
        }
    }

    // MARK: - Wording

    func noticeText(_ notice: HaidNotice) -> String {
        switch notice {
        case .shorterThanMinimum(let days):
            return String(
                format: NSLocalizedString("haid_notice_shorter", comment: ""),
                days,
                madhab.displayName
            )
        case .longerThanMaximum(let kind, let days):
            return String(
                format: NSLocalizedString(
                    kind == .nifas ? "haid_notice_longer_nifas" : "haid_notice_longer_haid",
                    comment: ""
                ),
                days,
                madhab.displayName
            )
        case .purityShorterThanMinimum(let days):
            return String(
                format: NSLocalizedString("haid_notice_purity", comment: ""),
                days,
                madhab.displayName
            )
        }
    }

    func dateText(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    func hijriText(_ date: Date) -> String {
        hijriFormatter.string(from: date)
    }

    static func kindName(_ kind: BleedingKind) -> String {
        NSLocalizedString(kind == .nifas ? "haid_kind_nifas" : "haid_kind_haid", comment: "")
    }

    static func daysText(_ days: Int) -> String {
        String(
            format: NSLocalizedString(days == 1 ? "haid_day_count_one" : "haid_day_count", comment: ""),
            days
        )
    }

    static func errorText(for result: HaidManager.SaveResult) -> String? {
        switch result {
        case .saved:
            return nil
        case .notFound:
            return NSLocalizedString("haid_error_not_found", comment: "")
        case .endBeforeStart:
            return NSLocalizedString("haid_error_end_before_start", comment: "")
        case .inFuture:
            return NSLocalizedString("haid_error_future", comment: "")
        case .overlapsPeriod:
            return NSLocalizedString("haid_error_overlap", comment: "")
        }
    }

    static func formatter(
        _ template: String,
        timeZone: TimeZone,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> DateFormatter {
        var calendar = calendar
        calendar.timeZone = timeZone
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }
}
