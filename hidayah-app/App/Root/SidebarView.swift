//
//  SidebarView.swift
//  hidayah-app
//

import SwiftUI

/// The sidebar on wide screens: Home, Search and every feature that is on,
/// grouped, with Settings at the end.
struct SidebarView: View {
    let selection: SidebarItem?
    let onSelect: (SidebarItem) -> Void
    let onOpenSettings: () -> Void

    @Environment(\.featureAvailability) private var availability

    var body: some View {
        List(selection: selectionBinding) {
            Section {
                tabRow(.home, item: .home)

                if availability.isVisible(.search) {
                    tabRow(.search, item: .search)
                }
            }

            ForEach(SidebarSection.allCases) { section in
                let features = section.features.filter(availability.isEnabled)

                if !features.isEmpty {
                    Section(section.title) {
                        ForEach(features) { feature in
                            Label {
                                Text(feature.title)
                            } icon: {
                                FeatureIcon(
                                    systemName: feature.icon,
                                    assetName: feature.assetIcon,
                                    size: 17
                                )
                            }
                            .tag(SidebarItem.feature(feature))
                        }
                    }
                }
            }

            Section {
                Button(action: onOpenSettings) {
                    Label {
                        Text(NSLocalizedString("setting_header_title", comment: ""))
                            .foregroundColor(.primary)
                    } icon: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
        }
        .listStyle(.sidebar)
    }

    private var selectionBinding: Binding<SidebarItem?> {
        Binding(
            get: { selection },
            set: { item in
                if let item {
                    onSelect(item)
                }
            }
        )
    }

    private func tabRow(_ tab: AppTab, item: SidebarItem) -> some View {
        Label(tab.title, systemImage: tab.selectedIcon)
            .tag(item)
    }
}
