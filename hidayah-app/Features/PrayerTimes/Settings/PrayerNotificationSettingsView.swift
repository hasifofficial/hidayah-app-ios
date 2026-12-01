//
//  PrayerNotificationSettingsView.swift
//  hidayah-app
//

import SwiftUI
import UIKit

/// Which prayers notify, the early reminder and the azan that plays.
struct PrayerNotificationSettingsView: View {
    let viewModel: PrayerSettingsViewModel

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var activeSelection: PrayerSettingsViewModel.Selection?

    var body: some View {
        List {
            if !viewModel.isNotificationAllowed {
                accessRow
            }

            SettingsToggleRow(
                icon: "bell",
                title: NSLocalizedString("prayer_setting_notification_toggle", comment: ""),
                isOn: Binding(
                    get: { viewModel.notificationsEnabled },
                    set: { viewModel.setNotificationsEnabled($0) }
                )
            )

            if viewModel.notificationsEnabled {
                header("prayer_setting_prayers_section")

                ForEach(Prayer.obligatory) { prayer in
                    prayerRow(prayer)
                }

                if !viewModel.visibleSunnah.isEmpty {
                    header("prayer_setting_sunnah_section")

                    ForEach(viewModel.visibleSunnah) { prayer in
                        prayerRow(prayer)
                    }
                }

                header("prayer_setting_reminder_section")

                SettingsActionRow(
                    icon: "alarm",
                    title: NSLocalizedString("prayer_setting_reminder_title", comment: ""),
                    value: viewModel.reminderValue
                ) {
                    activeSelection = .reminder
                }

                header("prayer_setting_message_section")

                SettingsActionRow(
                    icon: "text.bubble",
                    title: NSLocalizedString("prayer_setting_tone_title", comment: ""),
                    value: viewModel.toneValue
                ) {
                    activeSelection = .tone
                }

                messagePreview

                header("prayer_setting_azan_section")

                ForEach(AzanSound.allCases) { sound in
                    azanRow(sound)
                }

                PrayerSettingsNote(text: NSLocalizedString("prayer_setting_azan_note", comment: ""))
            }
        }
        .prayerSettingsList()
        .navigationTitle(NSLocalizedString("prayer_setting_notification_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) {
            await viewModel.checkNotificationAccess()
        }
        .onDisappear(perform: viewModel.stopPreview)
        .sheet(item: $activeSelection) { selection in
            PrayerSelectionSheet(viewModel: viewModel, selection: selection)
        }
    }

    private func header(_ key: String) -> some View {
        SettingsSectionHeader(title: NSLocalizedString(key, comment: ""))
    }

    private var accessRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSLocalizedString("prayer_notifications_denied", comment: ""))
                .font(.system(size: 13))
                .foregroundColor(.primary)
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
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .settingsListRow()
    }

    private func prayerRow(_ prayer: Prayer) -> some View {
        PrayerToggleRow(
            prayer: prayer,
            isOn: Binding(
                get: { viewModel.notifies(prayer) },
                set: { viewModel.setNotifies($0, for: prayer) }
            )
        )
    }

    /// The next notification in the chosen tone, drawn like one.
    private var messagePreview: some View {
        let preview = viewModel.messagePreview()

        return HStack(alignment: .top, spacing: 12) {
            Image("hidayah_logo")
                .resizable()
                .scaledToFit()
                .padding(4)
                .frame(width: 38, height: 38)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(preview.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.title)

                Text(preview.body)
                    .font(.system(size: 13))
                    .foregroundColor(.title.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.lightGreen.opacity(0.14), lineWidth: 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .settingsListRow()
        .accessibilityElement(children: .combine)
    }

    private func azanRow(_ sound: AzanSound) -> some View {
        let isAvailable = sound.isAvailable()
        let isSelected = viewModel.azanSound == sound

        return Button {
            viewModel.selectAzan(sound)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon(for: sound))
                    .font(.system(size: 18))
                    .frame(width: 32, height: 32)
                    .foregroundColor(isAvailable ? .primary : .textGray)

                Text(sound.title)
                    .font(.system(size: 14))
                    .foregroundColor(isAvailable ? .primary : .textGray)

                Spacer(minLength: 8)

                if isAvailable {
                    Image(systemName: isSelected ? "circle.fill" : "circle")
                        .foregroundColor(isSelected ? .lightGreen : .textGray)
                } else {
                    Text(NSLocalizedString("prayer_azan_coming_soon", comment: ""))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.textGray)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .settingsListRow()
    }

    private func icon(for sound: AzanSound) -> String {
        switch sound {
        case .system:
            return "iphone.radiowaves.left.and.right"
        case .silent:
            return "speaker.slash"
        default:
            return viewModel.previewingSound == sound ? "speaker.wave.2.fill" : "speaker.wave.2"
        }
    }
}
