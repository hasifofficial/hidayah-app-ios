//
//  PrayerSetupView.swift
//  hidayah-app
//

import SwiftUI
import UIKit

/// The prayer times setup, one question at a time, presented over the
/// Prayer Times screen. The prayer card's mosque scene sits on top and its
/// sky moves on with each step, from night to Dhuha, while the question
/// slides in the way the user is going.
struct PrayerSetupView: View {
    let viewModel: PrayerSetupViewModel

    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 20)

            PrayerSetupScene(phase: scenePhase(for: viewModel.step))
                .padding(.top, 12)

            ZStack {
                stepContent
                    .id(viewModel.step)
                    .transition(slide)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .clipped()

            VStack(spacing: 10) {
                buttons
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.45, bounce: 0.2), value: viewModel.step)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isNotificationDenied)
        .background(PrayerSetupBackdrop(phase: scenePhase(for: viewModel.step)))
        .presentationBackground(.sheetBackground)
        .onDisappear(perform: viewModel.settings.stopPreview)
    }

    /// In from the side the user is heading to, out the other.
    private var slide: AnyTransition {
        guard !reduceMotion else { return .opacity }
        let forward = viewModel.isMovingForward
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    /// The night turning to day across the steps: the moon at Isha, the
    /// first light at Fajr (the azan), sunrise, then the Dhuha sun. Phases
    /// keep counting past Isha so the sky always runs forward, and back
    /// again on Back.
    private func scenePhase(for step: PrayerSetupViewModel.Step) -> Double {
        let night = Prayer.isha.scenePhase
        let day = Double(Prayer.allCases.count)
        switch step {
        case .notifications:
            return night
        case .azan:
            return day + Prayer.fajr.scenePhase
        case .tone:
            return day + Prayer.sunrise.scenePhase
        case .shownTimes:
            return day + Prayer.dhuha.scenePhase
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
            Button(action: viewModel.goBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)
                    .frame(width: 36, height: 36)
                    .background(Color.backgroundGray, in: Circle())
            }
            .buttonStyle(.plain)
            .opacity(viewModel.canGoBack ? 1 : 0)
            .disabled(!viewModel.canGoBack)
            .accessibilityLabel(NSLocalizedString("prayer_onboarding_back", comment: ""))

            progress

            // Balances the back button so the bar stays centred.
            Color.clear.frame(width: 36, height: 36)
        }
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(Array(viewModel.steps.enumerated()), id: \.element) { index, _ in
                Capsule()
                    .fill(index <= viewModel.stepIndex ? Color.lightGreen : Color.backgroundGray)
                    .frame(height: 4)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(
            String(
                format: NSLocalizedString("prayer_onboarding_progress", comment: ""),
                viewModel.stepIndex + 1,
                viewModel.steps.count
            )
        )
    }

    // MARK: - Steps

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.step {
        case .notifications:
            page(
                title: "prayer_onboarding_notifications_title",
                text: "prayer_onboarding_notifications_message"
            ) {
                if viewModel.isNotificationDenied {
                    deniedNotice
                }
            }
        case .azan:
            page(
                title: "prayer_onboarding_azan_title",
                text: "prayer_onboarding_azan_message"
            ) {
                VStack(spacing: 8) {
                    ForEach(AzanSound.allCases) { sound in
                        let isAvailable = sound.isAvailable()
                        PrayerSetupOptionRow(
                            icon: sound.icon(isPlaying: viewModel.settings.previewingSound == sound),
                            title: sound.title,
                            isSelected: viewModel.settings.azanSound == sound,
                            unavailableText: isAvailable
                                ? nil
                                : NSLocalizedString("prayer_azan_coming_soon", comment: "")
                        ) {
                            viewModel.settings.selectAzan(sound)
                        }
                    }
                }

                note("prayer_setting_azan_note")
            }
        case .tone:
            let preview = viewModel.settings.messagePreview()
            page(
                title: "prayer_onboarding_tone_title",
                text: "prayer_onboarding_tone_message"
            ) {
                PrayerMessagePreview(title: preview.title, message: preview.body)
                    .animation(.easeInOut(duration: 0.2), value: viewModel.tone)

                VStack(spacing: 8) {
                    ForEach(PrayerMessageTone.allCases) { tone in
                        PrayerSetupOptionRow(
                            icon: "text.bubble",
                            title: tone.title,
                            isSelected: viewModel.tone == tone
                        ) {
                            viewModel.selectTone(tone)
                        }
                    }
                }
            }
        case .shownTimes:
            page(
                title: "prayer_onboarding_sunnah_title",
                text: "prayer_onboarding_sunnah_message"
            ) {
                VStack(spacing: 8) {
                    ForEach(Prayer.sunnah) { prayer in
                        sunnahCard(prayer)
                    }
                }

                note("prayer_onboarding_sunnah_note")
            }
        }
    }

    // MARK: - Buttons

    @ViewBuilder
    private var buttons: some View {
        if viewModel.step == .notifications {
            if viewModel.isNotificationDenied {
                AppPrimaryButton(
                    title: NSLocalizedString("prayer_onboarding_continue", comment: ""),
                    icon: "arrow.right",
                    isEnabled: true,
                    action: viewModel.continueWithoutAccess
                )
            } else {
                AppPrimaryButton(
                    title: NSLocalizedString("prayer_onboarding_notifications_on", comment: ""),
                    icon: "bell.fill",
                    isEnabled: !viewModel.isAskingForNotifications
                ) {
                    Task { await viewModel.turnOnNotifications() }
                }
            }

            AppSecondaryButton(
                title: NSLocalizedString("prayer_onboarding_notifications_off", comment: ""),
                icon: "bell.slash",
                action: viewModel.skipNotifications
            )
        } else {
            AppPrimaryButton(
                title: NSLocalizedString(continueKey, comment: ""),
                icon: viewModel.isLastStep ? "checkmark" : "arrow.right",
                isEnabled: true,
                action: viewModel.next
            )
        }
    }

    private var continueKey: String {
        guard viewModel.isLastStep else { return "prayer_onboarding_continue" }
        return viewModel.hasPlace ? "prayer_onboarding_finish" : "prayer_onboarding_done"
    }

    private func sunnahCard(_ prayer: Prayer) -> some View {
        let isShown = viewModel.isShown(prayer)

        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                IllustrationImage(name: prayer.illustration, size: 32)

                Text(prayer.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)

                Spacer(minLength: 8)

                Toggle(
                    String(format: NSLocalizedString("prayer_onboarding_show_format", comment: ""), prayer.displayName),
                    isOn: Binding(
                        get: { viewModel.isShown(prayer) },
                        set: { viewModel.setShown($0, for: prayer) }
                    )
                )
                .labelsHidden()
                .tint(.lightGreen)
            }

            if isShown && viewModel.notificationsEnabled {
                Divider()
                    .padding(.vertical, 10)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.notifies(prayer) },
                        set: { viewModel.setNotifies($0, for: prayer) }
                    )
                ) {
                    Text(NSLocalizedString("prayer_onboarding_sunnah_notify", comment: ""))
                        .font(.system(size: 13))
                        .foregroundColor(.textGray)
                }
                .tint(.lightGreen)
            }
        }
        .padding(14)
        .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Pieces

    private var deniedNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSLocalizedString("prayer_notifications_denied", comment: ""))
                .font(.system(size: 13))
                .foregroundColor(.title)
                .fixedSize(horizontal: false, vertical: true)

            Button(NSLocalizedString("prayer_open_system_settings", comment: "")) {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    openURL(url)
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.lightGreen)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func note(_ key: String) -> some View {
        Text(NSLocalizedString(key, comment: ""))
            .font(.system(size: 12))
            .foregroundColor(.textGray)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func page(
        title: String,
        text: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text(NSLocalizedString(title, comment: ""))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.title)

                    Text(NSLocalizedString(text, comment: ""))
                        .font(.system(size: 14))
                        .foregroundColor(.textGray)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

                content()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// The prayer card's mosque scene, whose moon sets and sun rises as the
/// phase moves from one step's time to the next.
struct PrayerSetupScene: View {
    let phase: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        PhaseAnimated(phase: phase) { phase in
            PrayerSceneArt(phase: phase)
        }
        .frame(width: 150, height: 150)
        .animation(reduceMotion ? nil : .easeInOut(duration: 1.2), value: phase)
        .accessibilityHidden(true)
    }
}

/// The step's scene, blurred into its sky behind the top of the sheet and
/// fading to the sheet's own colour, so the sky changes with the scene
/// while the questions and choices stay on a plain background.
struct PrayerSetupBackdrop: View {
    let phase: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.sheetBackground

            PhaseAnimated(phase: phase) { phase in
                sky(at: phase)
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 1.2), value: phase)
            .mask {
                LinearGradient(
                    stops: [
                        // White by the question, so its text stays on
                        // the sheet's own colour whatever the sky.
                        .init(color: .black, location: 0),
                        .init(color: .black.opacity(0.7), location: 0.2),
                        .init(color: .clear, location: 0.38),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func sky(at phase: Double) -> some View {
        ZStack {
            LinearGradient(
                colors: PrayerSceneStyle.at(phase).card.map(\.color),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Over a clear colour, so the scene takes the backdrop's size
            // instead of setting it.
            Color.clear
                .overlay(alignment: .top) {
                    PrayerSceneArt(phase: phase)
                        .aspectRatio(1, contentMode: .fill)
                        .scaleEffect(1.6)
                        .blur(radius: 16)
                        .opacity(0.8)
                }
                .clipped()
        }
        .opacity(0.75)
    }
}

/// One choice in a setup step, with a radio mark.
struct PrayerSetupOptionRow: View {
    let icon: String
    let title: String
    let isSelected: Bool
    var unavailableText: String?
    let action: () -> Void

    var body: some View {
        let isAvailable = unavailableText == nil

        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .frame(width: 28, height: 28)
                    .foregroundColor(isAvailable ? .title : .textGray)

                Text(title)
                    .font(.system(size: 15))
                    .foregroundColor(isAvailable ? .title : .textGray)

                Spacer(minLength: 8)

                if let unavailableText {
                    Text(unavailableText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.textGray)
                } else {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18))
                        .foregroundColor(isSelected ? .lightGreen : .textGray)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Color.lightGreen : .clear, lineWidth: 1.5)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
