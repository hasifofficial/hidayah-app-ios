//
//  HaidCalendarViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

/// A month grid of logged haid and nifas, the expected window and Ramadan.
@MainActor
@Observable
final class HaidCalendarViewModel {
    struct Day: Identifiable, Equatable {
        let date: Date
        let dayNumber: String
        let hijriDay: String
        let isInMonth: Bool
        let kind: BleedingKind?
        let isExpected: Bool
        let isRamadan: Bool
        let isToday: Bool
        let isFuture: Bool

        var id: Date { date }
    }

    /// What tapping a day offers.
    enum DayAction: Equatable, Hashable {
        case start(BleedingKind)
        case endHere
        case logPast
        case edit(UUID)
    }

    struct MonthPeriod: Identifiable, Equatable {
        let id: UUID
        let kind: BleedingKind
        let title: String
        let detail: String
    }

    /// The first day of the month shown.
    private(set) var month: Date
    /// The day whose actions are showing.
    var selectedDay: Day?

    let haid: HaidViewModel
    private var manager: HaidManager { haid.manager }
    private let gregorian: Calendar
    private let monthFormatter: DateFormatter
    private let hijriMonthFormatter: DateFormatter
    private let hijriDayFormatter: DateFormatter

    init(haid: HaidViewModel, firstWeekday: Int = Calendar.current.firstWeekday) {
        self.haid = haid

        let timeZone = haid.manager.calendar.timeZone
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        gregorian.firstWeekday = firstWeekday
        self.gregorian = gregorian

        monthFormatter = HaidViewModel.formatter("MMMM y", timeZone: timeZone)
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        hijriMonthFormatter = HaidViewModel.formatter("MMMM y", timeZone: timeZone, calendar: hijri)
        hijriDayFormatter = HaidViewModel.formatter("d", timeZone: timeZone, calendar: hijri)

        month = Self.startOfMonth(haid.manager.today, calendar: gregorian)
    }

    // MARK: - Month

    var monthTitle: String {
        monthFormatter.string(from: month)
    }

    /// The Hijri months the grid spans, such as "Jumada al-Akhirah – Rajab 1448".
    var hijriMonthTitle: String {
        let first = hijriMonthFormatter.string(from: month)
        let last = hijriMonthFormatter.string(from: lastDayOfMonth)
        return first == last ? first : "\(first) – \(last)"
    }

    var weekdaySymbols: [String] {
        let symbols = gregorian.veryShortStandaloneWeekdaySymbols
        let start = gregorian.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    func showPreviousMonth() {
        month = gregorian.date(byAdding: .month, value: -1, to: month) ?? month
    }

    func showNextMonth() {
        month = gregorian.date(byAdding: .month, value: 1, to: month) ?? month
    }

    var canShowNextMonth: Bool {
        month < Self.startOfMonth(manager.today, calendar: gregorian)
            || expectedDays.contains { $0 >= nextMonth }
    }

    // MARK: - Grid

    /// Whole weeks covering the month, with the neighbouring months' days
    /// at either end.
    var days: [Day] {
        let leading = (gregorian.component(.weekday, from: month) - gregorian.firstWeekday + 7) % 7
        let daysInMonth = gregorian.range(of: .day, in: .month, for: month)?.count ?? 30
        let cells = Int((Double(leading + daysInMonth) / 7).rounded(.up)) * 7
        let expected = Set(expectedDays)
        let today = manager.today

        return (0..<cells).map { index in
            let date = manager.calendar.addingDays(index - leading, to: month)
            return Day(
                date: date,
                dayNumber: "\(gregorian.component(.day, from: date))",
                hijriDay: hijriDayFormatter.string(from: date),
                isInMonth: gregorian.isDate(date, equalTo: month, toGranularity: .month),
                kind: date <= today ? manager.period(on: date)?.kind : nil,
                isExpected: expected.contains(date),
                isRamadan: manager.calendar.ramadanYear(of: date) != nil,
                isToday: date == today,
                isFuture: date > today
            )
        }
    }

    /// Dashed days: the rest of an ongoing haid up to when it usually ends,
    /// or the window the next haid may start in.
    private var expectedDays: [Date] {
        let calendar = manager.calendar

        if let end = manager.expectedEnd {
            let remaining = calendar.days(from: manager.today, to: end)
            guard remaining > 0 else { return [] }
            return (1...remaining).map { calendar.addingDays($0, to: manager.today) }
        }

        guard case .available(let estimate) = manager.estimate else { return [] }
        let length = calendar.days(from: estimate.windowStart, to: estimate.windowEnd)
        return (0...max(length, 0)).map {
            calendar.addingDays($0, to: estimate.windowStart)
        }
    }

    // MARK: - Days

    func actions(for day: Day) -> [DayAction] {
        guard !day.isFuture else { return [] }

        if let period = manager.period(on: day.date) {
            var actions: [DayAction] = []
            if period.isOngoing {
                actions.append(.endHere)
            }
            actions.append(.edit(period.id))
            return actions
        }

        var actions: [DayAction] = []
        let laterPeriod = manager.periods.contains { $0.startDate > day.date }
        if manager.ongoingPeriod == nil && !laterPeriod {
            actions.append(.start(.haid))
            actions.append(.start(.nifas))
        }
        actions.append(.logPast)
        return actions
    }

    func title(for day: Day) -> String {
        haid.dateText(day.date)
    }

    func subtitle(for day: Day) -> String {
        let hijri = haid.hijriText(day.date)
        guard let period = manager.period(on: day.date) else { return hijri }

        let dayNumber = manager.calendar.days(from: period.startDate, to: day.date) + 1
        return String(
            format: NSLocalizedString("haid_calendar_day_of_period", comment: ""),
            HaidViewModel.kindName(period.kind),
            dayNumber,
            hijri
        )
    }

    func actionTitle(_ action: DayAction) -> String {
        switch action {
        case .start(.haid):
            return NSLocalizedString("haid_calendar_start_haid", comment: "")
        case .start(.nifas):
            return NSLocalizedString("haid_calendar_start_nifas", comment: "")
        case .endHere:
            return NSLocalizedString("haid_calendar_end_here", comment: "")
        case .logPast:
            return NSLocalizedString("haid_calendar_log_past", comment: "")
        case .edit:
            return NSLocalizedString("haid_calendar_edit", comment: "")
        }
    }

    /// Runs `action` on `day`. Returns where to go next, or an error.
    func perform(_ action: DayAction, on day: Day) -> Result<HaidViewModel.Destination?, CalendarError> {
        switch action {
        case .start(let kind):
            if let message = haid.start(kind, on: day.date) {
                return .failure(CalendarError(message: message))
            }
            return .success(nil)
        case .endHere:
            if let message = haid.end(on: day.date) {
                return .failure(CalendarError(message: message))
            }
            return .success(nil)
        case .logPast:
            return .success(.add(startDate: day.date))
        case .edit(let id):
            return .success(.edit(id))
        }
    }

    struct CalendarError: Error, Equatable {
        let message: String
    }

    // MARK: - Month list

    /// Periods touching the month shown, oldest first.
    var monthPeriods: [MonthPeriod] {
        let nextMonth = nextMonth
        return manager.periods
            .filter { period in
                period.startDate < nextMonth
                    && (period.endDate ?? manager.today) >= month
            }
            .map { period in
                let row = haid.history.first { $0.id == period.id }
                return MonthPeriod(
                    id: period.id,
                    kind: period.kind,
                    title: row?.title ?? "",
                    detail: row?.detail ?? ""
                )
            }
    }

    // MARK: - Helpers

    private var nextMonth: Date {
        gregorian.date(byAdding: .month, value: 1, to: month) ?? month
    }

    private var lastDayOfMonth: Date {
        manager.calendar.addingDays(-1, to: nextMonth)
    }

    private static func startOfMonth(_ date: Date, calendar: Calendar) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }
}
