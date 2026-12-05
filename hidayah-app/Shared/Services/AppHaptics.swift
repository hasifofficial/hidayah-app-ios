//
//  AppHaptics.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

#if os(watchOS)
import WatchKit
#else
import UIKit
#endif

@MainActor
enum AppHaptics {
    #if os(watchOS)
    private static func play(_ type: WKHapticType) {
        WKInterfaceDevice.current().play(type)
    }

    static func tap() {
        play(.click)
    }

    /// The Watch has no adjustable strength, so stronger taps play a
    /// firmer pattern.
    static func impact(intensity: Double) {
        play(intensity > 0.7 ? .directionUp : .click)
    }

    static func selection() {
        play(.click)
    }

    static func success() {
        play(.success)
    }

    /// A long, firm buzz that stands apart from the per-tap click.
    static func milestone() {
        play(.notification)
    }
    #else
    private static let impact = UIImpactFeedbackGenerator(style: .light)
    private static let notification = UINotificationFeedbackGenerator()

    static func tap() {
        impact.prepare()
        impact.impactOccurred(intensity: 0.8)
    }

    /// A firm tap whose strength follows `intensity` (0...1).
    static func impact(intensity: Double) {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        generator.impactOccurred(intensity: CGFloat(min(max(intensity, 0), 1)))
    }

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func success() {
        notification.prepare()
        notification.notificationOccurred(.success)
    }

    /// A strong double buzz that stands apart from the per-tap click,
    /// so it can be felt without looking at the screen.
    static func milestone() {
        notification.prepare()
        notification.notificationOccurred(.warning)
    }
    #endif
}
