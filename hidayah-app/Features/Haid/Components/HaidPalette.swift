//
//  HaidPalette.swift
//  hidayah-app
//

import SwiftUI
import UIKit

/// Soft rose tones for Haid & Nifas, a little lighter in dark mode.
enum HaidPalette {
    static let rose = dynamic(
        light: UIColor(red: 0.78, green: 0.31, blue: 0.46, alpha: 1),
        dark: UIColor(red: 0.93, green: 0.55, blue: 0.67, alpha: 1)
    )
    /// Nifas days: a paler rose so the two kinds read apart.
    static let nifas = dynamic(
        light: UIColor(red: 0.93, green: 0.62, blue: 0.72, alpha: 1),
        dark: UIColor(red: 0.72, green: 0.42, blue: 0.53, alpha: 1)
    )
    static let roseText = dynamic(
        light: UIColor(red: 0.45, green: 0.14, blue: 0.24, alpha: 1),
        dark: UIColor(red: 0.98, green: 0.85, blue: 0.89, alpha: 1)
    )
    static let cardFill = rose.opacity(0.12)
    static let ghuslTeal = dynamic(
        light: UIColor(red: 0.06, green: 0.43, blue: 0.34, alpha: 1),
        dark: UIColor(red: 0.62, green: 0.88, blue: 0.80, alpha: 1)
    )

    static func color(for kind: BleedingKind) -> Color {
        kind == .nifas ? nifas : rose
    }

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}
