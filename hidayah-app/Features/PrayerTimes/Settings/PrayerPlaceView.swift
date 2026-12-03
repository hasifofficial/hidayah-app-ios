//
//  PrayerPlaceView.swift
//  hidayah-app
//

import SwiftUI
import UIKit

/// Chooses where prayer times are for: the device's location or a city.
struct PrayerPlaceView: View {
    let viewModel: PrayerSettingsViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var text = ""

    var body: some View {
        List {
            if text.isEmpty {
                currentLocationRow

                if let problem = viewModel.locationProblem {
                    PrayerSettingsNote(text: problem)

                    if viewModel.manager.problem == .locationDenied {
                        systemSettingsRow
                    }
                }

                PrayerSettingsNote(text: NSLocalizedString("prayer_setup_privacy", comment: ""))
            } else {
                searchResults
            }
        }
        .prayerSettingsList()
        .navigationTitle(NSLocalizedString("prayer_setting_place_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $text,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text(NSLocalizedString("prayer_place_search_prompt", comment: ""))
        )
        .autocorrectionDisabled()
        .onChange(of: text) { _, text in
            viewModel.search(text)
        }
    }

    private var currentLocationRow: some View {
        Button {
            Task {
                await viewModel.useCurrentLocation()
                if viewModel.locationProblem == nil { dismiss() }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "location.fill")
                    .font(.system(size: 18))
                    .frame(width: 32, height: 32)
                    .foregroundColor(.lightGreen)

                VStack(alignment: .leading, spacing: 2) {
                    Text(NSLocalizedString("prayer_setup_use_location", comment: ""))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)

                    if viewModel.manager.hasPlace {
                        Text(viewModel.placeValue)
                            .font(.system(size: 12))
                            .foregroundColor(.textGray)
                    }
                }

                Spacer(minLength: 8)

                if viewModel.isLocating {
                    ProgressView()
                } else if viewModel.isAutomaticPlace {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.lightGreen)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isLocating)
        .settingsListRow()
    }

    private var systemSettingsRow: some View {
        Button(NSLocalizedString("prayer_open_system_settings", comment: "")) {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        }
        .buttonStyle(.plain)
        .font(.system(size: 14, weight: .semibold))
        .foregroundColor(.lightGreen)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .settingsListRow()
    }

    @ViewBuilder
    private var searchResults: some View {
        switch viewModel.searchState {
        case .idle:
            EmptyView()
        case .searching:
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .settingsListRow()
        case .failed:
            PrayerSettingsNote(text: NSLocalizedString("prayer_place_search_failed", comment: ""))
        case .results(let places) where places.isEmpty:
            PrayerSettingsNote(text: NSLocalizedString("prayer_place_search_empty", comment: ""))
        case .results(let places):
            ForEach(Array(places.enumerated()), id: \.offset) { _, place in
                Button {
                    Task {
                        await viewModel.selectPlace(place)
                        dismiss()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "mappin.circle")
                            .font(.system(size: 18))
                            .frame(width: 32, height: 32)
                            .foregroundColor(.primary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name)
                                .font(.system(size: 14))
                                .foregroundColor(.primary)

                            if let region = place.region {
                                Text(region)
                                    .font(.system(size: 12))
                                    .foregroundColor(.textGray)
                            }
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .settingsListRow()
            }
        }
    }
}
