//
//  SettingView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI
import MessageUI

struct SettingsView: View {
    let viewModel: SettingsViewModel
    var onOpenTrackerSettings: (() -> Void)? = nil
    var onOpenWidgetGuide: (() -> Void)? = nil
    var onOpenHomeShortcuts: (() -> Void)? = nil
    var onOpenPrayerSettings: (() -> Void)? = nil
    var onOpenQuranSettings: (() -> Void)? = nil
    var onOpenHisnSettings: (() -> Void)? = nil
    /// The Rakaat counter's focus mode. The Rakaat section is left out when
    /// nil.
    var rakaatFocusMode: Binding<Bool>? = nil
    var languageStore: AppLanguageStore = .shared

    @AppStorage(
        Storage.StorageKey.appAppearance.rawValue,
        store: Storage.userDefaults
    ) private var appearance = AppAppearance.system

    @Environment(\.featureAvailability) private var availability
    @Environment(\.whatsNewRelease) private var whatsNewRelease

    @State private var safariURL: URL?
    @State private var showingMail = false
    @State private var showingMathuratReadingSettings = false
    @State private var showingWhatsNew = false
    @State private var showingAppearanceSelection = false
    @State private var showingLanguageSelection = false
    @State private var appLanguage: AppLanguage?
    /// Chosen in the language sheet; its notice waits for the sheet to
    /// close, as an alert raised while it closes is dropped.
    @State private var languageChangedInSheet: AppLanguage?
    @State private var languageAwaitingRestart: AppLanguage?

    /// Settings > Developer in a Release build; Debug builds always show it.
    @AppStorage(
        Storage.StorageKey.developerMode.rawValue,
        store: Storage.userDefaults
    ) private var developerModeOn = false
    @State private var versionTaps = 0
    @State private var lastVersionTap: Date?
    /// Shown in place of the version for a moment after developer mode changes.
    @State private var developerModeNotice: String?
    @State private var copiedDeviceID = false
    @State private var deviceID: String?

    var body: some View {
        List {
            SettingsSectionHeader(
                title: NSLocalizedString(
                    "setting_general_section_title",
                    comment: ""
                ),
                topPadding: 16
            )

            SettingsActionRow(
                icon: appearance.icon,
                title: NSLocalizedString(
                    "setting_appearance_title",
                    comment: ""
                ),
                value: NSLocalizedString(appearance.titleKey, comment: "")
            ) {
                showingAppearanceSelection = true
            }

            SettingsActionRow(
                icon: "character.bubble",
                title: NSLocalizedString(
                    "setting_language_title",
                    comment: ""
                ),
                value: currentLanguage.title
            ) {
                showingLanguageSelection = true
            }

            SettingsSectionHeader(
                title: NSLocalizedString(
                    "setting_home_section_title",
                    comment: ""
                )
            )

            SettingsActionRow(
                icon: "house",
                title: NSLocalizedString(
                    "setting_home_shortcuts_title",
                    comment: ""
                )
            ) {
                onOpenHomeShortcuts?()
            }

            if availability.isEnabled(.prayer) {
                SettingsSectionHeader(
                    title: NSLocalizedString(
                        "setting_prayer_section_title",
                        comment: ""
                    )
                )

                SettingsActionRow(
                    icon: "clock",
                    title: NSLocalizedString(
                        "setting_prayer_title",
                        comment: ""
                    )
                ) {
                    onOpenPrayerSettings?()
                }
            }

            if showsReadingSection {
                SettingsSectionHeader(
                    title: NSLocalizedString(
                        "setting_reading_section_title",
                        comment: ""
                    )
                )

                if availability.isEnabled(.quran) {
                    SettingsActionRow(
                        icon: "book.closed",
                        title: NSLocalizedString(
                            "setting_reading_quran_title",
                            comment: ""
                        )
                    ) {
                        onOpenQuranSettings?()
                    }
                }

                if availability.isEnabled(.mathurat) {
                    SettingsActionRow(
                        icon: "sun.horizon",
                        title: NSLocalizedString(
                            "setting_reading_mathurat_title",
                            comment: ""
                        )
                    ) {
                        showingMathuratReadingSettings = true
                    }
                }

                if availability.isEnabled(.hisn) {
                    SettingsActionRow(
                        icon: "hands.and.sparkles",
                        title: NSLocalizedString(
                            "setting_reading_hisn_title",
                            comment: ""
                        )
                    ) {
                        onOpenHisnSettings?()
                    }
                }
            }

            if availability.isEnabled(.tracker) {
                SettingsSectionHeader(
                    title: NSLocalizedString(
                        "setting_tracker_section_title",
                        comment: ""
                    )
                )

                SettingsActionRow(
                    icon: "checklist.checked",
                    title: NSLocalizedString(
                        "setting_tracker_title",
                        comment: ""
                    )
                ) {
                    onOpenTrackerSettings?()
                }
            }

            if let rakaatFocusMode, availability.isEnabled(.rakaat) {
                SettingsSectionHeader(
                    title: NSLocalizedString(
                        "setting_rakaat_section_title",
                        comment: ""
                    )
                )

                SettingsToggleRow(
                    icon: "moon",
                    title: NSLocalizedString(
                        "setting_rakaat_focus_title",
                        comment: ""
                    ),
                    isOn: rakaatFocusMode
                )
            }

            SettingsSectionHeader(
                title: NSLocalizedString(
                    "setting_widgets_section_title",
                    comment: ""
                )
            )

            SettingsActionRow(
                icon: "square.grid.2x2",
                title: NSLocalizedString(
                    "setting_widgets_action_title",
                    comment: ""
                )
            ) {
                onOpenWidgetGuide?()
            }

            SettingsSectionHeader(
                title: NSLocalizedString(
                    "setting_notification_section_title",
                    comment: ""
                )
            )

            SettingsToggleRow(
                icon: "bell",
                title: NSLocalizedString(
                    "setting_notification_alkahf_title",
                    comment: ""
                ),
                isOn: Binding(
                    get: { viewModel.allowKahfReminder },
                    set: { viewModel.setKahfReminder($0) }
                )
            )

            SettingsToggleRow(
                icon: "flame",
                title: NSLocalizedString(
                    "setting_notification_tracker_cheerleader_title",
                    comment: ""
                ),
                isOn: Binding(
                    get: { viewModel.allowTrackerCheerleader },
                    set: { viewModel.setTrackerCheerleader($0) }
                )
            )

            SettingsSectionHeader(
                title: NSLocalizedString(
                    "setting_support_section_title",
                    comment: ""
                )
            )

            SettingsActionRow(
                icon: "text.bubble",
                title: NSLocalizedString(
                    "setting_support_feedback_title",
                    comment: ""
                )
            ) {
                sendFeedback()
            }

            SettingsSectionHeader(
                title: NSLocalizedString(
                    "setting_about_section_title",
                    comment: ""
                )
            )

            if whatsNewRelease != nil {
                SettingsActionRow(
                    icon: "sparkles",
                    title: NSLocalizedString(
                        "setting_whats_new_title",
                        comment: ""
                    )
                ) {
                    showingWhatsNew = true
                }
            }

            SettingsActionRow(
                icon: "info.circle",
                title: NSLocalizedString(
                    "setting_about_us_title",
                    comment: ""
                )
            ) {
                openSafari(Constants.websiteUrl)
            }

            SettingsActionRow(
                icon: "book.pages",
                title: NSLocalizedString(
                    "setting_about_privacy_title",
                    comment: ""
                )
            ) {
                openSafari(Constants.privacyUrl)
            }

            SettingsActionRow(
                icon: "book.pages",
                title: NSLocalizedString(
                    "setting_about_term_title",
                    comment: ""
                )
            ) {
                openSafari(Constants.termConditionUrl)
            }

            if showsDeveloperSection {
                developerSection
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.sheetBackground)
        .safeAreaInset(edge: .bottom) {
            versionLabel
        }
        .sheet(isPresented: $showingAppearanceSelection) {
            SelectionView(
                title: NSLocalizedString(
                    "setting_appearance_drawer_title",
                    comment: ""
                ),
                items: AppAppearance.allCases.map {
                    ItemSelector(
                        title: NSLocalizedString($0.titleKey, comment: ""),
                        value: $0.rawValue,
                        item: nil
                    )
                },
                selectedValue: appearance.rawValue,
                onSelect: { item in
                    guard let choice = AppAppearance(rawValue: item.value) else { return }

                    appearance = choice
                }
            )
        }
        .sheet(
            isPresented: $showingLanguageSelection,
            onDismiss: {
                languageAwaitingRestart = languageChangedInSheet
                languageChangedInSheet = nil
            }
        ) {
            SelectionView(
                title: NSLocalizedString(
                    "setting_language_drawer_title",
                    comment: ""
                ),
                items: AppLanguage.allCases.map {
                    ItemSelector(title: $0.title, value: $0.rawValue, item: nil)
                },
                selectedValue: currentLanguage.rawValue,
                onSelect: { item in
                    guard let choice = AppLanguage(rawValue: item.value),
                          choice != currentLanguage else { return }

                    languageStore.setLanguage(choice)
                    appLanguage = choice
                    languageChangedInSheet = choice
                }
            )
        }
        .alert(
            NSLocalizedString("setting_language_restart_title", comment: ""),
            isPresented: Binding(
                get: { languageAwaitingRestart != nil },
                set: { isPresented in
                    if !isPresented {
                        languageAwaitingRestart = nil
                    }
                }
            )
        ) {
            Button(NSLocalizedString("common_ok", comment: "")) {}
        } message: {
            Text(
                NSLocalizedString(
                    "setting_language_restart_message",
                    comment: ""
                )
            )
        }
        .sheet(isPresented: $showingMathuratReadingSettings) {
            ReadingSettingsView(book: .mathurat)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingWhatsNew) {
            if let whatsNewRelease {
                WhatsNewView(release: whatsNewRelease)
            }
        }
        .sheet(isPresented: $showingMail) {
            MailView(
                subject: feedbackSubject,
                recipients: [Constants.feedbackEmail]
            ) {
                showingMail = false
            }
            .ignoresSafeArea()
        }
        .sheet(
            isPresented: Binding(
                get: { safariURL != nil },
                set: { isPresented in
                    if !isPresented {
                        safariURL = nil
                    }
                }
            )
        ) {
            if let safariURL {
                SafariView(url: safariURL)
                    .ignoresSafeArea()
            }
        }
    }

    private var showsReadingSection: Bool {
        availability.isEnabled(.quran)
            || availability.isEnabled(.mathurat)
            || availability.isEnabled(.hisn)
    }

    private var currentLanguage: AppLanguage {
        appLanguage ?? languageStore.language
    }

    private var versionLabel: some View {
        Text(developerModeNotice ?? viewModel.versionText)
            .font(.system(size: 14))
            .foregroundColor(.textGray)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.sheetBackground)
            .contentShape(Rectangle())
            .onTapGesture(perform: versionTapped)
    }

    private var showsDeveloperSection: Bool {
        DeveloperMode.isAlwaysOn || developerModeOn
    }

    @ViewBuilder
    private var developerSection: some View {
        SettingsSectionHeader(
            title: NSLocalizedString(
                "setting_developer_section_title",
                comment: ""
            )
        )

        SettingsActionRow(
            icon: "iphone",
            title: NSLocalizedString(
                "setting_developer_device_id_title",
                comment: ""
            ),
            value: copiedDeviceID
                ? NSLocalizedString("setting_developer_copied", comment: "")
                : shortDeviceID,
            showsDisclosure: false
        ) {
            copyDeviceID()
        }
        .onAppear { deviceID = DeviceID.current }

        SettingsActionRow(
            icon: "flag",
            title: NSLocalizedString(
                "setting_developer_flags_title",
                comment: ""
            ),
            value: ExperimentsPortal.environmentName,
            showsDisclosure: false
        ) {}
    }

    /// The start of the ID, enough to recognise it; tapping copies all of it.
    private var shortDeviceID: String {
        guard let deviceID else {
            return NSLocalizedString("setting_developer_device_id_unavailable", comment: "")
        }
        return String(deviceID.prefix(8)) + "…"
    }

    private func copyDeviceID() {
        guard let deviceID = DeviceID.current else { return }
        UIPasteboard.general.string = deviceID
        copiedDeviceID = true
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            copiedDeviceID = false
        }
    }

    /// Ten quick taps on the version show or hide the Developer section in a
    /// Release build. Debug builds always show it, so taps do nothing there.
    private func versionTapped() {
        guard !DeveloperMode.isAlwaysOn else { return }
        let now = Date()
        if let lastVersionTap, now.timeIntervalSince(lastVersionTap) > DeveloperMode.maxTapGap {
            versionTaps = 0
        }
        lastVersionTap = now
        versionTaps += 1
        guard versionTaps >= DeveloperMode.tapsToToggle else { return }

        versionTaps = 0
        developerModeOn.toggle()
        let notice = NSLocalizedString(
            developerModeOn ? "setting_developer_mode_on" : "setting_developer_mode_off",
            comment: ""
        )
        developerModeNotice = notice
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if developerModeNotice == notice { developerModeNotice = nil }
        }
    }

    private var feedbackSubject: String {
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let buildNumber = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""

        return String(
            format: NSLocalizedString(
                "setting_support_feedback_mail_title",
                comment: ""
            ),
            appVersion,
            buildNumber
        )
    }

    private func openSafari(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }

        safariURL = url
    }

    private func sendFeedback() {
        guard MFMailComposeViewController.canSendMail() else { return }

        showingMail = true
    }
}
