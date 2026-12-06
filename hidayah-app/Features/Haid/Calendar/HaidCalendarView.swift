//
//  HaidCalendarView.swift
//  hidayah-app
//

import SwiftUI

/// Haid and nifas by month: logged days filled, the expected window dashed,
/// Ramadan outlined. Tapping a day starts, ends, logs or edits a period.
struct HaidCalendarView: View {
    @State var viewModel: HaidCalendarViewModel

    @State private var destination: HaidViewModel.Destination?
    @State private var error: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 12) {
                    monthHeader

                    LazyVGrid(columns: columns, spacing: 4) {
                        ForEach(Array(viewModel.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                            Text(symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.textGray)
                                .frame(maxWidth: .infinity)
                        }

                        ForEach(viewModel.days) { day in
                            HaidCalendarDayCell(day: day) {
                                guard !day.isFuture else { return }
                                error = nil
                                viewModel.selectedDay = day
                            }
                        }
                    }

                    legend
                }
                .padding(16)
                .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .gesture(
                    DragGesture(minimumDistance: 30).onEnded { value in
                        if value.translation.width < -40, viewModel.canShowNextMonth {
                            withAnimation { viewModel.showNextMonth() }
                        } else if value.translation.width > 40 {
                            withAnimation { viewModel.showPreviousMonth() }
                        }
                    }
                )

                monthList
            }
            .padding(16)
        }
        .background(AppGradientBackground())
        .navigationTitle(NSLocalizedString("haid_calendar_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $destination) { destination in
            HaidDestinationView(viewModel: viewModel.haid, destination: destination)
        }
        .sheet(item: $viewModel.selectedDay) { day in
            daySheet(day)
                .presentationDetents([.height(sheetHeight(for: day))])
                .presentationDragIndicator(.visible)
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                withAnimation { viewModel.showPreviousMonth() }
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(NSLocalizedString("haid_calendar_previous", comment: ""))

            Spacer()

            VStack(spacing: 2) {
                Text(viewModel.monthTitle)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.title)
                Text(viewModel.hijriMonthTitle)
                    .font(.system(size: 12))
                    .foregroundColor(.textGray)
            }

            Spacer()

            Button {
                withAnimation { viewModel.showNextMonth() }
            } label: {
                Image(systemName: "chevron.right")
                    // The header's colour would hide the disabled state, so
                    // dim it here once there's nothing further ahead.
                    .foregroundColor(viewModel.canShowNextMonth ? .title : .textGray.opacity(0.35))
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .disabled(!viewModel.canShowNextMonth)
            .accessibilityLabel(NSLocalizedString("haid_calendar_next", comment: ""))
        }
        .font(.system(size: 15, weight: .semibold))
        .foregroundColor(.title)
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem(NSLocalizedString("haid_kind_haid", comment: "")) {
                RoundedRectangle(cornerRadius: 3).fill(HaidPalette.rose)
            }
            legendItem(NSLocalizedString("haid_kind_nifas", comment: "")) {
                RoundedRectangle(cornerRadius: 3).fill(HaidPalette.nifas)
            }
            legendItem(NSLocalizedString("haid_calendar_expected", comment: "")) {
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(HaidPalette.rose, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
            }
            legendItem(NSLocalizedString("haid_calendar_ramadan", comment: "")) {
                RoundedRectangle(cornerRadius: 3).strokeBorder(Color.lightGreen, lineWidth: 1.5)
            }
        }
        .font(.system(size: 11))
        .foregroundColor(.textGray)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legendItem<Swatch: View>(_ title: String, @ViewBuilder swatch: () -> Swatch) -> some View {
        HStack(spacing: 5) {
            swatch().frame(width: 11, height: 11)
            Text(title)
        }
    }

    @ViewBuilder
    private var monthList: some View {
        let periods = viewModel.monthPeriods

        // Title above the card, like History and Qada Fasting's sections.
        VStack(alignment: .leading, spacing: 10) {
            Text(NSLocalizedString("haid_calendar_this_month", comment: ""))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.title)
                .padding(.horizontal, 4)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 8) {
                if periods.isEmpty {
                    Text(NSLocalizedString("haid_calendar_month_empty", comment: ""))
                        .font(.system(size: 13))
                        .foregroundColor(.textGray)
                }

                ForEach(periods) { period in
                    HaidHistoryRowView(
                        row: HaidViewModel.HistoryRow(
                            id: period.id,
                            kind: period.kind,
                            title: period.title,
                            detail: period.detail,
                            hasNotice: false
                        )
                    ) {
                        destination = .edit(period.id)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func daySheet(_ day: HaidCalendarViewModel.Day) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.title(for: day))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.title)
                Text(viewModel.subtitle(for: day))
                    .font(.system(size: 13))
                    .foregroundColor(.textGray)
            }

            ForEach(viewModel.actions(for: day), id: \.self) { action in
                let title = viewModel.actionTitle(action)
                if case .start = action {
                    HaidFilledButton(title: title) { run(action, on: day) }
                } else if case .endHere = action {
                    HaidFilledButton(title: title) { run(action, on: day) }
                } else {
                    HaidOutlineButton(title: title) { run(action, on: day) }
                }
            }

            HaidFormError(message: error)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sheetHeight(for day: HaidCalendarViewModel.Day) -> CGFloat {
        CGFloat(120 + viewModel.actions(for: day).count * 56)
    }

    private func run(_ action: HaidCalendarViewModel.DayAction, on day: HaidCalendarViewModel.Day) {
        switch viewModel.perform(action, on: day) {
        case .success(let next):
            viewModel.selectedDay = nil
            if let next {
                destination = next
            }
        case .failure(let failure):
            error = failure.message
        }
    }
}

struct HaidCalendarDayCell: View {
    let day: HaidCalendarViewModel.Day
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(day.dayNumber)
                    .font(.system(size: 14, weight: day.isToday ? .bold : .medium))
                Text(day.hijriDay)
                    .font(.system(size: 10))
                    .opacity(0.7)
            }
            .foregroundColor(foreground)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(day.kind.map(HaidPalette.color(for:)) ?? .clear)
            }
            .overlay {
                if day.isExpected && day.kind == nil {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(HaidPalette.rose, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                } else if day.isRamadan {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.lightGreen, lineWidth: 1.5)
                }
            }
            .overlay {
                if day.isToday {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .inset(by: 3)
                        .strokeBorder(Color.title.opacity(0.5), lineWidth: 1)
                }
            }
            .opacity(day.isInMonth ? 1 : 0.35)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
    }

    private var foreground: Color {
        if day.kind != nil { return .white }
        return day.isFuture ? .textGray : .title
    }

    private var accessibilityText: String {
        var parts = [day.dayNumber]
        if let kind = day.kind {
            parts.append(HaidViewModel.kindName(kind))
        } else if day.isExpected {
            parts.append(NSLocalizedString("haid_calendar_expected", comment: ""))
        }
        if day.isRamadan {
            parts.append(NSLocalizedString("haid_calendar_ramadan", comment: ""))
        }
        return parts.joined(separator: ", ")
    }
}
