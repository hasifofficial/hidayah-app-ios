//
//  PrayerTimeRow.swift
//  hidayah-app
//

import SwiftUI

/// One time of the day, with the switch for its azan notification.
struct PrayerTimeRow: View {
    let prayer: Prayer
    let time: String
    let isCurrent: Bool
    let notifies: Bool
    /// Nil for sunrise, which doesn't notify.
    let onToggleNotification: (() -> Void)?

    var body: some View {
        HStack(spacing: 14) {
            HStack(spacing: 14) {
                PrayerSceneArt(prayer: prayer)
                    .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 2) {
                    Text(prayer.displayName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.title)

                    if isCurrent {
                        Text(NSLocalizedString("prayer_now_label", comment: ""))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.lightGreen)
                    }
                }

                Spacer(minLength: 8)

                Text(time)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.title)
            }
            .accessibilityElement(children: .combine)

            if let onToggleNotification {
                Button(action: onToggleNotification) {
                    Image(systemName: notifies ? "bell.fill" : "bell.slash")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(notifies ? .lightGreen : .textGray)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    String(
                        format: NSLocalizedString("prayer_bell_accessibility", comment: ""),
                        prayer.displayName
                    )
                )
                .accessibilityAddTraits(notifies ? .isSelected : [])
            } else {
                Color.clear
                    .frame(width: 40, height: 44)
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(isCurrent ? Color.lightGreen.opacity(0.14) : Color.backgroundGray)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.lightGreen.opacity(isCurrent ? 0.5 : 0.08), lineWidth: 1)
        }
    }
}
