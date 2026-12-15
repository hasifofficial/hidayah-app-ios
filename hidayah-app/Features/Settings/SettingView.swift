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

    @State private var activeSelection: SettingsSelection?
    @State private var safariURL: URL?
    @State private var showingMail = false
    @State private var showingQuranReadingSettings = false
    @State private var showingWhatsNew = false
    @State private var showingAppearanceSelection = false
    @State private var showingLanguageSelection = false
    @State private var appLanguage: AppLanguage?
    /// Chosen in the language sheet; its notice waits for the sheet to
    /// close, as an alert raised while it closes is dropped.
    @State private var languageChangedInSheet: AppLanguage?
    @State private var languageAwaitingRestart: AppLanguage?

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

            if availability.isEnabled(.quran) {
                SettingsSectionHeader(
                    title: NSLocalizedString(
                        "setting_quran_section_title",
                        comment: ""
                    )
                )

                SettingsActionRow(
                    icon: "speaker.wave.2.bubble",
                    title: NSLocalizedString(
                        "setting_quran_recitation_title",
                        comment: ""
                    ),
                    value: viewModel.selectedRecitationName
                ) {
                    openSelection(.recitation)
                }

                SettingsActionRow(
                    icon: "globe",
                    title: NSLocalizedString(
                        "setting_quran_translation_title",
                        comment: ""
                    ),
                    value: viewModel.selectedTranslationName
                ) {
                    openSelection(.translation)
                }

                SettingsActionRow(
                    icon: "text.book.closed",
                    title: NSLocalizedString(
                        "setting_quran_font_size_title",
                        comment: ""
                    )
                ) {
                    showingQuranReadingSettings = true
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
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.sheetBackground)
        .safeAreaInset(edge: .bottom) {
            versionLabel
        }
        .task {
            viewModel.loadEditionsIfNeeded()
        }
        .sheet(item: $activeSelection) { selection in
            SelectionView(
                title: selection.title,
                items: viewModel.items(for: selection),
                selectedValue: viewModel.selectedValue(for: selection),
                onSelect: { item in
                    viewModel.select(item, for: selection)
                }
            )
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
        .sheet(isPresented: $showingQuranReadingSettings) {
            ReadingSettingsView(showsReadingMode: true)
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

    private var currentLanguage: AppLanguage {
        appLanguage ?? languageStore.language
    }

    private var versionLabel: some View {
        Text(viewModel.versionText)
            .font(.system(size: 14))
            .foregroundColor(.textGray)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.sheetBackground)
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

    private func openSelection(_ selection: SettingsSelection) {
        guard !viewModel.items(for: selection).isEmpty else { return }

        activeSelection = selection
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
