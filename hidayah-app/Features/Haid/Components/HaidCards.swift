//
//  HaidCards.swift
//  hidayah-app
//
//  The cards on the Haid & Nifas screen.
//

import SwiftUI

/// What is happening now, with the main actions.
struct HaidStatusCard: View {
    let status: HaidViewModel.Status
    let canReopen: Bool
    let onStart: () -> Void
    let onGaveBirth: () -> Void
    let onEnd: () -> Void
    let onReopen: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            if let progress = status.progress {
                ZStack {
                    Circle()
                        .stroke(HaidPalette.nifas.opacity(0.25), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(HaidPalette.rose, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    IllustrationImage(name: Illustration.nifas, size: 68)
                }
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
            } else {
                ZStack {
                    HaidHeroBackdrop()
                    IllustrationImage(
                        name: AppFeature.haid.illustration,
                        size: status.kind == nil ? 104 : 84
                    )
                }
                .frame(height: status.kind == nil ? 120 : 96)
            }

            VStack(spacing: 4) {
                if status.kind == .nifas {
                    Text(NSLocalizedString("haid_nifas_congratulations", comment: ""))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(HaidPalette.rose)
                        .multilineTextAlignment(.center)
                }

                Text(status.title)
                    .font(.system(size: status.kind == nil ? 18 : 26, weight: .bold, design: .rounded))
                    .foregroundColor(HaidPalette.roseText)
                    .multilineTextAlignment(.center)

                Text(status.detail)
                    .font(.system(size: 13))
                    .foregroundColor(HaidPalette.rose)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if let expectedEnd = status.expectedEnd {
                    Label(expectedEnd, systemImage: "calendar.badge.clock")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(HaidPalette.roseText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(HaidPalette.rose.opacity(0.12), in: Capsule())
                        .padding(.top, 4)
                }
            }

            if status.kind != nil {
                HaidFilledButton(title: NSLocalizedString("haid_action_end", comment: ""), action: onEnd)
            } else {
                HaidFilledButton(title: NSLocalizedString("haid_action_start", comment: ""), action: onStart)
                HaidOutlineButton(title: NSLocalizedString("haid_action_gave_birth", comment: ""), action: onGaveBirth)
                if canReopen {
                    HaidOutlineButton(title: NSLocalizedString("haid_action_reopen", comment: ""), action: onReopen)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(HaidPalette.cardFill, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// A gentle note: guidance while a period is ongoing, or a madhab notice.
struct HaidNoteCard: View {
    let icon: String
    let text: String
    var tint: Color = .textGray

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(tint)
                .frame(width: 20)
                .accessibilityHidden(true)

            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.title)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Reminds her to do ghusl once a period ends, until she taps done.
struct HaidGhuslCard: View {
    /// Which period has just ended, shown above the title.
    let reason: String?
    let onDone: () -> Void

    @State private var showsInfo = false

    private let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(HaidPalette.ghuslGreen.opacity(0.22))
                        .frame(width: 84, height: 84)
                        .blur(radius: 16)
                    Circle()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: 62, height: 62)
                        .blur(radius: 4)
                    IllustrationImage(name: Illustration.ghusl, size: 58)
                }
                .frame(width: 70, height: 70)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    if let reason {
                        Text(reason)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(HaidPalette.ghuslGreen)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(HaidPalette.ghuslGreen.opacity(0.12), in: Capsule())
                            .padding(.bottom, 2)
                    }

                    HStack(spacing: 6) {
                        Text(NSLocalizedString("haid_ghusl_title", comment: ""))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(.title)

                        Button {
                            showsInfo = true
                        } label: {
                            Image(systemName: "info.circle")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(HaidPalette.ghuslGreen)
                                .frame(width: 30, height: 30)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(NSLocalizedString("haid_ghusl_info_title", comment: ""))
                    }

                    Text(NSLocalizedString("haid_ghusl_message", comment: ""))
                        .font(.system(size: 13))
                        .foregroundColor(.textGray)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            Button(action: onDone) {
                Label(NSLocalizedString("haid_ghusl_done", comment: ""), systemImage: "checkmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(HaidPalette.ghuslGreen, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background {
            shape.fill(
                LinearGradient(
                    colors: [HaidPalette.ghuslGreen.opacity(0.16), HaidPalette.ghuslGreen.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
        .overlay(alignment: .topTrailing) {
            // A faint drop in the corner, so the card doesn't feel flat.
            Image(systemName: "drop.fill")
                .font(.system(size: 76))
                .foregroundColor(HaidPalette.ghuslGreen.opacity(0.07))
                .rotationEffect(.degrees(18))
                .offset(x: 10, y: -8)
                .accessibilityHidden(true)
        }
        .overlay {
            shape.stroke(HaidPalette.ghuslGreen.opacity(0.14), lineWidth: 1)
        }
        .clipShape(shape)
        .sheet(isPresented: $showsInfo) {
            HaidGhuslInfoView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

struct HaidQadaOfferCard: View {
    let message: String
    let daysText: String
    @Binding var days: Int
    let onAdd: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                // Qada Fasting's own illustration, so it's clear where the days go.
                IllustrationImage(name: AppFeature.qada.illustration, size: 32)
                    .accessibilityHidden(true)
                Text(NSLocalizedString("haid_qada_title", comment: ""))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.title)
            }

            Text(message)
                .font(.system(size: 13))
                .foregroundColor(.textGray)
                .fixedSize(horizontal: false, vertical: true)

            Stepper(
                value: $days,
                in: 1...QadaYear.maxOwedDays
            ) {
                Text(daysText)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)
            }

            HStack(spacing: 10) {
                AppPrimaryButton(
                    title: NSLocalizedString("haid_qada_add", comment: ""),
                    icon: "plus",
                    isEnabled: true,
                    action: onAdd
                )
                AppSecondaryButton(
                    title: NSLocalizedString("haid_qada_skip", comment: ""),
                    icon: "xmark",
                    action: onSkip
                )
            }

            Text(NSLocalizedString("haid_qada_skip_hint", comment: ""))
                .font(.system(size: 11))
                .foregroundColor(.textGray)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct HaidEstimateCardView: View {
    let card: HaidViewModel.EstimateCard

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            details
            IllustrationImage(name: Illustration.haidCalendar, size: 58)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(HaidPalette.cardFill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(card.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(HaidPalette.rose)

            if let headline = card.headline {
                Text(headline)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(HaidPalette.roseText)
            }

            if let countdown = card.countdown {
                if card.isLate {
                    Label(countdown, systemImage: "clock.badge.exclamationmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.orange)
                } else {
                    Text(countdown)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(HaidPalette.roseText)
                }
            }

            if let detail = card.detail {
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundColor(HaidPalette.rose)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if card.isLate {
                Text(NSLocalizedString("haid_estimate_late_note", comment: ""))
                    .font(.system(size: 12))
                    .foregroundColor(.title)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if card.mayFallInRamadan {
                Label(NSLocalizedString("haid_estimate_ramadan", comment: ""), systemImage: "moon.stars")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.lightGreen)
            }

            if card.headline != nil {
                Text(NSLocalizedString("haid_estimate_disclaimer", comment: ""))
                    .font(.system(size: 11))
                    .foregroundColor(.textGray)
                    .padding(.top, 2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Her cycle in numbers: average lengths, range and regularity.
struct HaidStatsCardView: View {
    let card: HaidViewModel.StatsCard

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NSLocalizedString("haid_stats_title", comment: ""))
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(HaidPalette.rose)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(card.tiles) { tile in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tile.value)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(HaidPalette.roseText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(tile.label)
                            .font(.system(size: 12))
                            .foregroundColor(.textGray)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(HaidPalette.rose.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }

            Text(card.footnote)
                .font(.system(size: 11))
                .foregroundColor(.textGray)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// A soft rose glow behind the drop at the top of the status card.
private struct HaidHeroBackdrop: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(HaidPalette.rose.opacity(0.18))
                .frame(width: 130, height: 130)
                .blur(radius: 24)
            Circle()
                .fill(Color.white.opacity(0.35))
                .frame(width: 96, height: 96)
                .blur(radius: 6)
        }
        .accessibilityHidden(true)
    }
}

struct HaidHistoryRowView: View {
    let row: HaidViewModel.HistoryRow
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Circle()
                    .fill(HaidPalette.color(for: row.kind))
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(row.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.title)
                    Text(row.detail)
                        .font(.system(size: 12))
                        .foregroundColor(.textGray)
                }

                Spacer(minLength: 8)

                if row.hasNotice {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundColor(.orange)
                        .accessibilityLabel(NSLocalizedString("haid_history_has_notice", comment: ""))
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.textGray)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct HaidFilledButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(HaidPalette.rose, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct HaidOutlineButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(HaidPalette.roseText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(HaidPalette.rose.opacity(0.6), lineWidth: 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
