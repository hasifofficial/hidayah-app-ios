//
//  QiblaARView.swift
//  hidayah-app
//

import AVFoundation
import SwiftUI
import UIKit

/// Full-screen camera view that lays a prayer mat on the floor facing the
/// Qibla, with a readout of how far to turn.
struct QiblaARView: View {
    /// Qibla bearing in degrees clockwise from true north.
    let bearing: Double
    let distanceText: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var heading: Double?
    @State private var isAligned = false
    @State private var isPlaced = false
    @State private var failure: QiblaARFailure?
    @State private var resetToken = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let failure {
                failureMessage(for: failure)
            } else {
                QiblaARScene(
                    bearing: bearing,
                    resetToken: resetToken,
                    onHeading: updateHeading,
                    onPlaced: { isPlaced = $0 },
                    onFailure: { failure = $0 }
                )
                .ignoresSafeArea()

                hud
            }
        }
        .overlay(alignment: .top) { topBar }
        .statusBarHidden()
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            checkCameraAccess()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: State

    private var offset: Double? {
        heading.map { QiblaMath.signedDelta(from: $0, to: bearing) }
    }

    private func updateHeading(_ newHeading: Double?) {
        heading = newHeading
        guard let offset else { return }
        let wasAligned = isAligned
        isAligned = QiblaARGeometry.isAligned(offset: offset, wasAligned: wasAligned)
        if isAligned && !wasAligned {
            AppHaptics.success()
        }
    }

    private func checkCameraAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            failure = .cameraDenied
        default:
            // Not determined: ARKit asks when the session starts.
            break
        }
    }

    // MARK: Pieces

    private var topBar: some View {
        HStack(alignment: .top) {
            circleButton(
                systemImage: "xmark",
                label: NSLocalizedString("qibla_ar_close", comment: ""),
                action: { dismiss() }
            )

            Spacer()

            VStack(spacing: 1) {
                Text(NSLocalizedString("qibla_header_title", comment: ""))
                    .font(.headline)
                if let distanceText {
                    Text(distanceText)
                        .font(.caption)
                        .opacity(0.8)
                }
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.5), radius: 4)
            .accessibilityElement(children: .combine)

            Spacer()

            circleButton(
                systemImage: "arrow.counterclockwise",
                label: NSLocalizedString("qibla_ar_reset", comment: ""),
                action: { resetToken += 1 }
            )
            .opacity(failure == nil ? 1 : 0)
            .disabled(failure != nil)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func circleButton(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .environment(\.colorScheme, .dark)
        }
        .accessibilityLabel(label)
    }

    private var hud: some View {
        VStack(spacing: 10) {
            Spacer()

            if isPlaced {
                Text(NSLocalizedString("qibla_ar_move_hint", comment: ""))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .shadow(color: .black.opacity(0.6), radius: 3)
                    .transition(.opacity)
            }

            readout
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .animation(.easeInOut(duration: 0.25), value: isPlaced)
        .animation(.easeInOut(duration: 0.25), value: isAligned)
    }

    private var readout: some View {
        HStack(spacing: 14) {
            Image(systemName: readoutIcon)
                .font(.system(size: 26, weight: .bold))
                .contentTransition(.symbolEffect(.replace))

            VStack(alignment: .leading, spacing: 2) {
                Text(readoutTitle)
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: abs(offset ?? 0)))
                Text(readoutSubtitle)
                    .font(.subheadline)
                    .opacity(0.8)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)

            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(maxWidth: 420)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(isAligned ? AnyShapeStyle(Color.lightGreen) : AnyShapeStyle(.ultraThinMaterial))
                .environment(\.colorScheme, .dark)
        }
        .accessibilityElement(children: .combine)
    }

    private var readoutIcon: String {
        guard let offset else { return "location.north.line" }
        if isAligned { return "checkmark.circle.fill" }
        return offset > 0 ? "arrow.turn.up.right" : "arrow.turn.up.left"
    }

    private var readoutTitle: String {
        if isAligned {
            return NSLocalizedString("qibla_aligned_title", comment: "")
        }
        guard let offset else { return "–" }
        return "\(Int(abs(offset).rounded()))°"
    }

    private var readoutSubtitle: String {
        if isAligned {
            return NSLocalizedString("qibla_guidance_aligned", comment: "")
        }
        guard let offset else {
            return NSLocalizedString("qibla_ar_point_hint", comment: "")
        }
        return offset > 0
            ? NSLocalizedString("qibla_guidance_right", comment: "")
            : NSLocalizedString("qibla_guidance_left", comment: "")
    }

    @ViewBuilder
    private func failureMessage(for failure: QiblaARFailure) -> some View {
        switch failure {
        case .cameraDenied:
            QiblaMessageView(
                icon: "camera",
                title: NSLocalizedString("qibla_ar_camera_denied_title", comment: ""),
                message: NSLocalizedString("qibla_ar_camera_denied_message", comment: ""),
                actionTitle: NSLocalizedString("qibla_denied_action", comment: ""),
                action: openSettings
            )
        case .unsupported:
            QiblaMessageView(
                icon: "arkit",
                title: NSLocalizedString("qibla_ar_unsupported_title", comment: ""),
                message: NSLocalizedString("qibla_ar_unsupported_message", comment: "")
            )
        case .failed:
            QiblaMessageView(
                icon: "exclamationmark.triangle",
                title: NSLocalizedString("qibla_ar_failed_title", comment: ""),
                message: NSLocalizedString("qibla_ar_failed_message", comment: ""),
                actionTitle: NSLocalizedString("qibla_ar_try_again", comment: ""),
                action: {
                    self.failure = nil
                    resetToken += 1
                }
            )
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}
