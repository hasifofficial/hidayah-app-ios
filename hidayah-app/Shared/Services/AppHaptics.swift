//
//  AppHaptics.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

#if os(watchOS)
import WatchKit
#else
import AudioToolbox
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

    /// The Watch has no plain vibration, so this plays its strongest
    /// built-in pattern.
    static func vibrate() {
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

    /// A full system vibration, longer and stronger than any haptic.
    /// Follows the iPhone's own vibration setting.
    static func vibrate() {
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }
    #endif
}
