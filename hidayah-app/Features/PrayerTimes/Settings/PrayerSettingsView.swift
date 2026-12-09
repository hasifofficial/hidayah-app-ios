//
//  PrayerSettingsView.swift
//  hidayah-app
//

import SwiftUI

/// Prayer times in Settings: the place, how times are worked out, and the
/// azan.
struct PrayerSettingsView: View {
    let viewModel: PrayerSettingsViewModel
    let onOpen: (SettingsRoute) -> Void

    @State private var activeSelection: PrayerSettingsViewModel.Selection?

    var body: some View {
        List {
            header("prayer_setting_place_section", topPadding: 16)

            SettingsActionRow(
                icon: "location",
                title: NSLocalizedString("prayer_setting_place_title", comment: ""),
                value: viewModel.placeValue
            ) {
                onOpen(.prayerPlace)
            }

            header("prayer_setting_notification_section")

            SettingsActionRow(
                icon: "bell",
                title: NSLocalizedString("prayer_setting_notification_title", comment: ""),
                value: viewModel.notificationsValue
            ) {
                onOpen(.prayerNotifications)
            }

            header("prayer_setting_shown_section")

            ForEach(Prayer.optional) { prayer in
                PrayerToggleRow(
                    prayer: prayer,
                    isOn: Binding(
                        get: { viewModel.isShown(prayer) },
                        set: { viewModel.setShown($0, for: prayer) }
                    )
                )
            }

            PrayerSettingsNote(text: NSLocalizedString("prayer_setting_shown_note", comment: ""))

            header("prayer_setting_calculation_section")

            SettingsActionRow(
                icon: "function",
                title: NSLocalizedString("prayer_setting_method_title", comment: ""),
                value: viewModel.methodValue
            ) {
                activeSelection = .method
            }

            if let zone = viewModel.zoneValue {
                SettingsActionRow(
                    icon: "map",
                    title: NSLocalizedString("prayer_setting_zone_title", comment: ""),
                    value: zone
                ) {
                    activeSelection = .zone
                }
            }

            if let city = viewModel.cityValue {
                SettingsActionRow(
                    icon: "map",
                    title: NSLocalizedString("prayer_setting_city_title", comment: ""),
                    value: city
                ) {
                    activeSelection = .city
                }
            }

            SettingsActionRow(
                icon: "sun.max",
                title: NSLocalizedString("prayer_setting_asr_title", comment: ""),
                value: viewModel.manager.settings.asrMethod.title
            ) {
                activeSelection = .asr
            }

            SettingsActionRow(
                icon: "globe.europe.africa",
                title: NSLocalizedString("prayer_setting_highLatitude_title", comment: ""),
                value: viewModel.manager.settings.highLatitudeRule.title
            ) {
                activeSelection = .highLatitude
            }

            SettingsActionRow(
                icon: "plus.forwardslash.minus",
                title: NSLocalizedString("prayer_setting_adjust_title", comment: "")
            ) {
                onOpen(.prayerAdjustments)
            }

            PrayerSettingsNote(text: NSLocalizedString("prayer_setting_calculation_note", comment: ""))
        }
        .prayerSettingsList()
        .navigationTitle(NSLocalizedString("prayer_settings_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSelection) { selection in
            PrayerSelectionSheet(viewModel: viewModel, selection: selection)
        }
    }

    private func header(_ key: String, topPadding: CGFloat = 24) -> some View {
        SettingsSectionHeader(title: NSLocalizedString(key, comment: ""), topPadding: topPadding)
    }
}

/// One setting's choices.
struct PrayerSelectionSheet: View {
    let viewModel: PrayerSettingsViewModel
    let selection: PrayerSettingsViewModel.Selection

    var body: some View {
        SelectionView(
            title: selection.title,
            items: viewModel.items(for: selection),
            selectedValue: viewModel.selectedValue(for: selection),
            searchPrompt: selection.searchPrompt,
            onSelect: { viewModel.select($0, for: selection) }
        )
    }
}

/// A switch for one time of day, with its illustration.
struct PrayerToggleRow: View {
    let prayer: Prayer
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            IllustrationImage(name: prayer.illustration, size: 32)

            Text(prayer.displayName)
                .font(.system(size: 14))
                .foregroundColor(.primary)

            Spacer(minLength: 8)

            Toggle(prayer.displayName, isOn: $isOn)
                .labelsHidden()
                .tint(.lightGreen)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .settingsListRow()
    }
}

/// Small print under a group of settings.
struct PrayerSettingsNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundColor(.textGray)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 8)
            .settingsListRow()
    }
}

extension View {
    func prayerSettingsList() -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(.sheetBackground)
    }
}
