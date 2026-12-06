//
//  HaidForms.swift
//  hidayah-app
//
//  Starting, ending, logging and editing a period.
//

import SwiftUI

/// Starts a period today or on an earlier day. Nifas starts on the day of
/// birth.
struct HaidStartView: View {
    let today: Date
    /// Starts it and returns an error to show, or nil on success.
    let onStart: (BleedingKind, Date) -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var kind: BleedingKind
    @State private var date: Date
    @State private var error: String?

    init(initialKind: BleedingKind, today: Date, onStart: @escaping (BleedingKind, Date) -> String?) {
        self.today = today
        self.onStart = onStart
        _kind = State(initialValue: initialKind)
        _date = State(initialValue: today)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HaidFormSection(title: NSLocalizedString("haid_kind_section", comment: "")) {
                    HaidKindPicker(kind: $kind)

                    if kind == .nifas {
                        Text(NSLocalizedString("haid_nifas_miscarriage_note", comment: ""))
                            .font(.system(size: 12))
                            .foregroundColor(.textGray)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HaidFormSection(
                    title: NSLocalizedString(
                        kind == .nifas ? "haid_start_birth_section" : "haid_start_date_section",
                        comment: ""
                    )
                ) {
                    DatePicker("", selection: $date, in: ...today, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .tint(HaidPalette.rose)
                        .labelsHidden()
                        .onChange(of: date) { error = nil }

                    HaidFormError(message: error)
                }

                AppPrimaryButton(
                    title: NSLocalizedString("haid_action_start_confirm", comment: ""),
                    icon: "checkmark",
                    isEnabled: true
                ) {
                    if let message = onStart(kind, date) {
                        error = message
                    } else {
                        dismiss()
                    }
                }
            }
            .padding(16)
        }
        .background(.appBackground)
        .navigationTitle(NSLocalizedString("haid_start_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Picks one day, such as the last day of a period.
struct HaidDatePickerView: View {
    let title: String
    let sectionTitle: String
    let buttonTitle: String
    let range: ClosedRange<Date>
    /// Returns an error to show, or nil on success.
    let onConfirm: (Date) -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var date: Date
    @State private var error: String?

    init(
        title: String,
        sectionTitle: String,
        buttonTitle: String,
        range: ClosedRange<Date>,
        initialDate: Date,
        onConfirm: @escaping (Date) -> String?
    ) {
        self.title = title
        self.sectionTitle = sectionTitle
        self.buttonTitle = buttonTitle
        self.range = range
        self.onConfirm = onConfirm
        _date = State(initialValue: min(max(initialDate, range.lowerBound), range.upperBound))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HaidFormSection(title: sectionTitle) {
                    DatePicker("", selection: $date, in: range, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .tint(HaidPalette.rose)
                        .labelsHidden()
                        .onChange(of: date) { error = nil }

                    HaidFormError(message: error)
                }

                AppPrimaryButton(title: buttonTitle, icon: "checkmark", isEnabled: true) {
                    if let message = onConfirm(date) {
                        error = message
                    } else {
                        dismiss()
                    }
                }
            }
            .padding(16)
        }
        .background(.appBackground)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Logs a whole past period, or edits or deletes one.
struct HaidPeriodEditorView: View {
    enum Mode {
        case add(startDate: Date)
        case edit(HaidPeriod)
    }

    let viewModel: HaidViewModel
    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @State private var kind: BleedingKind
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var isOngoing: Bool
    @State private var error: String?
    @State private var isConfirmingDelete = false

    init(viewModel: HaidViewModel, mode: Mode) {
        self.viewModel = viewModel
        self.mode = mode

        switch mode {
        case .add(let start):
            let usualLength = 7
            _kind = State(initialValue: .haid)
            _startDate = State(initialValue: start)
            _endDate = State(
                initialValue: min(
                    viewModel.manager.calendar.addingDays(usualLength - 1, to: start),
                    viewModel.today
                )
            )
            _isOngoing = State(initialValue: false)
        case .edit(let period):
            _kind = State(initialValue: period.kind)
            _startDate = State(initialValue: period.startDate)
            _endDate = State(initialValue: period.endDate ?? viewModel.today)
            _isOngoing = State(initialValue: period.isOngoing)
        }
    }

    private var periodID: UUID? {
        if case .edit(let period) = mode { return period.id }
        return nil
    }

    private var canBeOngoing: Bool {
        viewModel.canBeOngoing(periodID: periodID, startDate: startDate)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HaidFormSection(title: NSLocalizedString("haid_kind_section", comment: "")) {
                    HaidKindPicker(kind: $kind)
                }

                HaidFormSection(title: NSLocalizedString("haid_editor_dates_section", comment: "")) {
                    DatePicker(
                        NSLocalizedString("haid_editor_start", comment: ""),
                        selection: $startDate,
                        in: ...viewModel.today,
                        displayedComponents: .date
                    )
                    .tint(HaidPalette.rose)

                    if canBeOngoing {
                        Toggle(NSLocalizedString("haid_editor_ongoing", comment: ""), isOn: $isOngoing)
                            .tint(HaidPalette.rose)
                    }

                    if !(isOngoing && canBeOngoing) {
                        DatePicker(
                            NSLocalizedString("haid_editor_end", comment: ""),
                            selection: $endDate,
                            in: startDate...max(startDate, viewModel.today),
                            displayedComponents: .date
                        )
                        .tint(HaidPalette.rose)
                    }

                    HaidFormError(message: error)
                }
                .font(.system(size: 15))
                .onChange(of: startDate) { error = nil }
                .onChange(of: endDate) { error = nil }
                .onChange(of: kind) { error = nil }

                if case .edit(let period) = mode {
                    ForEach(viewModel.manager.notices(for: period).map(viewModel.noticeText), id: \.self) { notice in
                        HaidNoteCard(icon: "exclamationmark.circle", text: notice, tint: .orange)
                    }
                }

                AppPrimaryButton(
                    title: NSLocalizedString("haid_editor_save", comment: ""),
                    icon: "checkmark",
                    isEnabled: true,
                    action: save
                )

                if periodID != nil {
                    Button(role: .destructive) {
                        isConfirmingDelete = true
                    } label: {
                        Label(NSLocalizedString("haid_editor_delete", comment: ""), systemImage: "trash")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                }
            }
            .padding(16)
        }
        .background(.appBackground)
        .navigationTitle(
            NSLocalizedString(periodID == nil ? "haid_editor_add_title" : "haid_editor_edit_title", comment: "")
        )
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            NSLocalizedString("haid_delete_title", comment: ""),
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(NSLocalizedString("haid_editor_delete", comment: ""), role: .destructive) {
                if case .edit(let period) = mode {
                    viewModel.periodPendingDeletion = period
                    viewModel.confirmDeletion()
                    dismiss()
                }
            }
        } message: {
            Text(NSLocalizedString("haid_delete_message", comment: ""))
        }
    }

    private func save() {
        var period: HaidPeriod
        switch mode {
        case .add:
            period = HaidPeriod(kind: kind, startDate: startDate)
            // A past period logged late needs no ghusl reminder.
            period.isGhuslAcknowledged = true
        case .edit(let original):
            period = original
            period.kind = kind
            period.startDate = startDate
        }
        period.endDate = (isOngoing && canBeOngoing) ? nil : endDate

        if let message = viewModel.save(period, isNew: periodID == nil) {
            error = message
        } else {
            dismiss()
        }
    }
}

struct HaidKindPicker: View {
    @Binding var kind: BleedingKind

    var body: some View {
        Picker(NSLocalizedString("haid_kind_section", comment: ""), selection: $kind) {
            ForEach(BleedingKind.allCases, id: \.self) { kind in
                Text(HaidViewModel.kindName(kind)).tag(kind)
            }
        }
        .pickerStyle(.segmented)
    }
}

struct HaidFormError: View {
    let message: String?

    var body: some View {
        if let message {
            Label(message, systemImage: "exclamationmark.circle.fill")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.orange)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A form section with its title above the card, styled like the section
/// titles on Qada Fasting and the Istiqamah Tracker.
struct HaidFormSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.title)
                .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 14) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.backgroundGray)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
            }
        }
    }
}
