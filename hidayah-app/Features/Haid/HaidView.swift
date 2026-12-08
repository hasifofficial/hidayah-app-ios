//
//  HaidView.swift
//  hidayah-app
//

import SwiftUI

/// Logs haid and nifas, shows the next-haid estimate, and offers to add
/// Ramadan days to Qada. Everything stays on the device.
struct HaidView: View {
    @Bindable var viewModel: HaidViewModel
    let onOpenCalendar: () -> Void
    /// Opens Settings from the navigation bar. No button when nil.
    var onOpenSettings: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HaidStatusCard(
                    status: viewModel.status,
                    canReopen: viewModel.canReopen,
                    onStart: { viewModel.destination = .start(.haid) },
                    onGaveBirth: { viewModel.destination = .start(.nifas) },
                    onEnd: { viewModel.destination = .end },
                    onReopen: viewModel.reopen
                )

                if let guidance = viewModel.guidance {
                    HaidNoteCard(icon: "info.circle", text: guidance)
                }

                ForEach(viewModel.currentNotices, id: \.self) { notice in
                    HaidNoteCard(icon: "exclamationmark.circle", text: notice, tint: .orange)
                }

                if viewModel.showsGhuslReminder {
                    HaidGhuslCard(reason: viewModel.ghuslReason, onDone: viewModel.acknowledgeGhusl)
                }

                ForEach(viewModel.qadaOffers) { offer in
                    HaidQadaOfferCard(
                        message: viewModel.qadaOfferMessage(offer),
                        daysText: viewModel.qadaDaysText(for: offer),
                        days: Binding(
                            get: { viewModel.qadaDays(for: offer) },
                            set: { viewModel.setQadaDays($0, for: offer) }
                        ),
                        onAdd: { viewModel.addToQada(offer) },
                        onSkip: { viewModel.skipQadaOffer(offer) }
                    )
                }

                if let card = viewModel.estimateCard {
                    HaidEstimateCardView(card: card)
                }

                if let stats = viewModel.statsCard {
                    HaidStatsCardView(card: stats)
                }

                calendarButton

                historySection

                Button {
                    viewModel.isSetupPresented = true
                } label: {
                    Label(viewModel.privacyFooter, systemImage: "lock")
                        .font(.system(size: 12))
                        .foregroundColor(.textGray)
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(16)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: viewModel.manager.periods)
        }
        .background(AppGradientBackground())
        .navigationTitle(NSLocalizedString("haid_header_title", comment: ""))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if let onOpenSettings {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onOpenSettings) {
                        Image(systemName: "ellipsis")
                            .foregroundColor(.primary)
                    }
                    .accessibilityLabel(NSLocalizedString("haid_settings_label", comment: ""))
                }
            }
        }
        .onAppear(perform: viewModel.onAppear)
        .navigationDestination(item: $viewModel.destination) { destination in
            HaidDestinationView(viewModel: viewModel, destination: destination)
        }
        .sheet(isPresented: $viewModel.isSetupPresented) {
            HaidSetupView(initialMadhab: viewModel.madhab) { madhab in
                viewModel.completeSetup(madhab: madhab)
            }
            .interactiveDismissDisabled(!viewModel.manager.hasCompletedSetup)
        }
    }

    private var calendarButton: some View {
        Button(action: onOpenCalendar) {
            HStack(spacing: 12) {
                IllustrationImage(name: Illustration.haidCalendar, size: 36)
                Text(NSLocalizedString("haid_calendar_open", comment: ""))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.textGray)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var historySection: some View {
        let rows = viewModel.history

        if !rows.isEmpty {
            // Title above the card, like Qada Fasting's section titles.
            VStack(alignment: .leading, spacing: 10) {
                Text(NSLocalizedString("haid_history_section", comment: ""))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.title)
                    .padding(.horizontal, 4)
                    .padding(.top, 4)

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(rows) { row in
                        HaidHistoryRowView(row: row) {
                            viewModel.destination = .edit(row.id)
                        }
                        if row.id != rows.last?.id {
                            Divider()
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }
}

/// The screens pushed from Haid & Nifas and its calendar.
struct HaidDestinationView: View {
    let viewModel: HaidViewModel
    let destination: HaidViewModel.Destination

    var body: some View {
        switch destination {
        case .start(let kind):
            HaidStartView(
                initialKind: kind,
                today: viewModel.today,
                onStart: viewModel.start
            )
        case .end:
            HaidDatePickerView(
                title: NSLocalizedString("haid_end_title", comment: ""),
                sectionTitle: NSLocalizedString("haid_end_date_section", comment: ""),
                buttonTitle: NSLocalizedString("haid_action_end", comment: ""),
                range: (viewModel.ongoingPeriod?.startDate ?? viewModel.today)...viewModel.today,
                initialDate: viewModel.today,
                onConfirm: viewModel.end
            )
        case .add(let startDate):
            HaidPeriodEditorView(viewModel: viewModel, mode: .add(startDate: startDate))
        case .edit(let id):
            if let period = viewModel.period(id: id) {
                HaidPeriodEditorView(viewModel: viewModel, mode: .edit(period))
            }
        }
    }
}
