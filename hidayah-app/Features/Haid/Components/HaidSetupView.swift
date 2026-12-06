//
//  HaidSetupView.swift
//  hidayah-app
//

import SwiftUI

/// The first-time sheet: what Haid & Nifas does, the madhab whose limits it
/// uses, and that everything stays on the device. Also opened later to
/// change the madhab.
struct HaidSetupView: View {
    let onContinue: (Madhab) -> Void

    @State private var madhab: Madhab

    init(initialMadhab: Madhab, onContinue: @escaping (Madhab) -> Void) {
        self.onContinue = onContinue
        _madhab = State(initialValue: initialMadhab)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Image(AppFeature.haid.illustration)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 110)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)

                    Text(NSLocalizedString("haid_setup_message", comment: ""))
                        .font(.system(size: 15))
                        .foregroundColor(.title)
                        .fixedSize(horizontal: false, vertical: true)

                    HaidFormSection(title: NSLocalizedString("haid_setup_madhab_section", comment: "")) {
                        VStack(spacing: 0) {
                            ForEach(Madhab.allCases, id: \.self) { option in
                                Button {
                                    madhab = option
                                } label: {
                                    HStack {
                                        Text(option.displayName)
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundColor(.title)
                                        Spacer()
                                        if option == madhab {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(HaidPalette.rose)
                                        }
                                    }
                                    .padding(.vertical, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(option == madhab ? .isSelected : [])

                                if option != Madhab.allCases.last {
                                    Divider()
                                }
                            }
                        }

                        Text(NSLocalizedString("haid_setup_madhab_note", comment: ""))
                            .font(.system(size: 12))
                            .foregroundColor(.textGray)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HaidNoteCard(
                        icon: "lock",
                        text: NSLocalizedString("haid_setup_privacy", comment: ""),
                        tint: HaidPalette.rose
                    )

                    AppPrimaryButton(
                        title: NSLocalizedString("haid_setup_continue", comment: ""),
                        icon: "checkmark",
                        isEnabled: true
                    ) {
                        onContinue(madhab)
                    }
                }
                .padding(16)
            }
            .background(.appBackground)
            .navigationTitle(NSLocalizedString("haid_header_title", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
