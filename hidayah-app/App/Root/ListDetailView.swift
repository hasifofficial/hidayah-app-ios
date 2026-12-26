//
//  ListDetailView.swift
//  hidayah-app
//

import SwiftUI

/// The list side of a list and what's open from it, the middle column of
/// the split view on wide screens.
struct ReadingListColumn<Destination: View>: View {
    @Binding var path: ListDetailPath
    /// Leaves the list for the screen it was opened from. Nil without one.
    let onLeave: (() -> Void)?
    @ViewBuilder let destination: (AppRoute) -> Destination

    var body: some View {
        NavigationStack(path: $path.lists) {
            destination(path.root)
                .toolbar {
                    if let onLeave {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(action: onLeave) {
                                Image(systemName: "chevron.backward")
                                    .foregroundColor(.primary)
                            }
                            .accessibilityLabel(NSLocalizedString("common_back", comment: ""))
                        }
                    }
                }
                .navigationDestination(for: AppRoute.self, destination: destination)
        }
        .environment(\.openReading, path.detail.first)
    }
}

/// The reading side: what was chosen from the list, or a hint until then.
struct ReadingDetailColumn<Destination: View>: View {
    @Binding var path: ListDetailPath
    @ViewBuilder let destination: (AppRoute) -> Destination

    var body: some View {
        NavigationStack(path: $path.detail) {
            ContentUnavailableView {
                Label {
                    Text(NSLocalizedString("list_detail_empty_title", comment: ""))
                } icon: {
                    IllustrationImage(
                        name: path.root.feature?.illustration ?? AppFeature.quran.illustration,
                        size: Illustration.emptyStateSize
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.appBackground)
            .navigationDestination(for: AppRoute.self) { route in
                destination(route)
                    // The list is right there to go back to.
                    .navigationBarBackButtonHidden(path.detail.first == route)
            }
        }
    }
}

extension EnvironmentValues {
    /// What the detail pane beside a list shows, so the list can mark its
    /// row. Nil when the list has the screen to itself.
    @Entry var openReading: AppRoute?
}

extension View {
    /// Outlines a list row while it's open in the pane beside the list.
    func openRow(_ isOpen: Bool) -> some View {
        overlay {
            if isOpen {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.lightGreen.opacity(0.10))
                    .strokeBorder(Color.lightGreen, lineWidth: 1.5)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }
}
