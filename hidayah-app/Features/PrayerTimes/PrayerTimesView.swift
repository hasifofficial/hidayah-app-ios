//
//  PrayerTimesView.swift
//  hidayah-app
//

import SwiftUI
import UIKit

/// Today's prayer times: the next prayer and how long is left, then every
/// time of the day with its azan switch.
struct PrayerTimesView: View {
    let viewModel: PrayerTimesViewModel
    let setupViewModel: PrayerSetupViewModel
    let onChoosePlace: () -> Void
    let onOpenSettings: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var sourceURL: URL?

    var body: some View {
        TimelineView(.everyMinute) { context in
            ScrollView {
                VStack(spacing: 16) {
                    switch viewModel.content {
                    case .setUp:
                        setUp
                    case .loading:
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.top, 80)
                    case .unavailable:
                        unavailable
                    case .times(let schedule):
                        times(schedule, now: context.date)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
        .background(AppGradientBackground())
        .navigationTitle(NSLocalizedString("prayer_header_title", comment: ""))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onOpenSettings) {
                    Image(systemName: "gearshape")
                        .foregroundColor(.primary)
                }
                .accessibilityLabel(NSLocalizedString("prayer_settings_title", comment: ""))
            }
        }
        .task {
            viewModel.goToToday()
            await viewModel.refresh()
        }
        // Closes by itself once the last step is passed.
        .sheet(isPresented: Binding(get: { viewModel.needsSetup }, set: { _ in })) {
            PrayerSetupView(viewModel: setupViewModel)
                .interactiveDismissDisabled()
        }
        .sheet(isPresented: Binding(
            get: { sourceURL != nil },
            set: { if !$0 { sourceURL = nil } }
        )) {
            if let sourceURL {
                SafariView(url: sourceURL)
                    .ignoresSafeArea()
            }
        }
    }

    // MARK: - Times

    @ViewBuilder
    private func times(_ schedule: PrayerSchedule, now: Date) -> some View {
        if let next = schedule.next(after: now) {
            PrayerHeroCard(schedule: schedule, next: next)
        }

        if let problem = viewModel.problemText {
            notice(problem)
        }

        dayPicker

        if let day = viewModel.shownDay {
            VStack(spacing: 8) {
                ForEach(schedule.visiblePrayers) { prayer in
                    PrayerTimeRow(
                        prayer: prayer,
                        time: schedule.timeText(day.time(prayer)),
                        isCurrent: schedule.current(at: now)
                            == PrayerMoment(prayer: prayer, date: day.time(prayer)),
                        notifies: viewModel.notifies(prayer),
                        onToggleNotification: prayer.canNotify
                            ? { viewModel.toggleNotification(for: prayer) }
                            : nil
                    )
                }
            }
        }

        if let source = viewModel.sourceText {
            Button {
                sourceURL = viewModel.sourceURL
            } label: {
                Text(sourceLabel(source, name: viewModel.sourceName))
                    .font(.system(size: 12))
                    .foregroundColor(.textGray)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isLink)
            .padding(.top, -4)
        }
    }

    /// The footer with the source's name green and underlined, as a link.
    private func sourceLabel(_ text: String, name: String?) -> AttributedString {
        var label = AttributedString(text)
        if let name, let range = label.range(of: name, options: .backwards) {
            label[range].foregroundColor = .lightGreen
            label[range].underlineStyle = .single
        }
        return label
    }

    private var dayPicker: some View {
        HStack(spacing: 12) {
            dayButton(
                "chevron.left",
                label: "prayer_previous_day",
                isEnabled: viewModel.canGoBack,
                action: viewModel.goBack
            )

            Button(action: viewModel.goToToday) {
                VStack(spacing: 2) {
                    Text(viewModel.dayTitle)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.title)

                    Text(viewModel.hijriText)
                        .font(.system(size: 12))
                        .foregroundColor(.textGray)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Not disabled, which would dim the title.
            .allowsHitTesting(!viewModel.isToday)

            dayButton(
                "chevron.right",
                label: "prayer_next_day",
                isEnabled: viewModel.canGoForward,
                action: viewModel.goForward
            )
        }
        .padding(.top, 4)
    }

    private func dayButton(
        _ icon: String,
        label: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isEnabled ? .title : .textGray.opacity(0.4))
                .frame(width: 44, height: 44)
                .background(Color.backgroundGray, in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(NSLocalizedString(label, comment: ""))
    }

    private func notice(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)

            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.title)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - No times

    private var setUp: some View {
        message(
            title: NSLocalizedString("prayer_setup_title", comment: ""),
            text: NSLocalizedString("prayer_setup_message", comment: "")
        ) {
            if let problem = viewModel.problemText {
                notice(problem)
            }

            AppPrimaryButton(
                title: NSLocalizedString(
                    viewModel.isLocating ? "prayer_setup_locating" : "prayer_setup_use_location",
                    comment: ""
                ),
                icon: "location.fill",
                isEnabled: !viewModel.isLocating
            ) {
                Task { await viewModel.useCurrentLocation() }
            }

            AppSecondaryButton(
                title: NSLocalizedString("prayer_setup_choose_city", comment: ""),
                icon: "magnifyingglass",
                action: onChoosePlace
            )

            if viewModel.manager.problem == .locationDenied {
                openSettingsButton
            }

            Text(NSLocalizedString("prayer_setup_privacy", comment: ""))
                .font(.system(size: 12))
                .foregroundColor(.textGray)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var unavailable: some View {
        message(
            title: NSLocalizedString("prayer_unavailable_title", comment: ""),
            text: viewModel.problemText ?? NSLocalizedString("prayer_problem_download", comment: "")
        ) {
            AppPrimaryButton(
                title: NSLocalizedString("prayer_try_again", comment: ""),
                icon: "arrow.clockwise",
                isEnabled: true
            ) {
                Task { await viewModel.refresh() }
            }

            AppSecondaryButton(
                title: NSLocalizedString("prayer_setup_choose_city", comment: ""),
                icon: "magnifyingglass",
                action: onChoosePlace
            )
        }
    }

    private var openSettingsButton: some View {
        Button(NSLocalizedString("prayer_open_system_settings", comment: "")) {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundColor(.lightGreen)
    }

    private func message(
        title: String,
        text: String,
        @ViewBuilder actions: () -> some View
    ) -> some View {
        VStack(spacing: 16) {
            IllustrationImage(name: AppFeature.prayer.illustration, size: 150)
                .padding(.vertical, 20)

            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.title)

                Text(text)
                    .font(.system(size: 14))
                    .foregroundColor(.textGray)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)

            actions()
        }
    }
}
