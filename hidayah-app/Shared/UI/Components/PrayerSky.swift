//
//  PrayerSky.swift
//  hidayah-app
//

import SwiftUI

/// The sky behind a prayer's card, matching its illustration and dark
/// enough for white text. Shared with the widget and the Watch.
struct PrayerSky: View {
    let prayer: Prayer

    var body: some View {
        LinearGradient(
            colors: Self.colors(for: prayer),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func colors(for prayer: Prayer) -> [Color] {
        hexes(for: prayer).map(rgb)
    }

    /// The sky's two colours as hex, for blending one sky into the next.
    static func hexes(for prayer: Prayer) -> [Int] {
        switch prayer {
        case .fajr:
            return [0x1E2A6B, 0x6A5BA8]
        case .sunrise:
            return [0x9A4A16, 0xBF6A26]
        case .israk:
            return [0x8A5312, 0xA8742A]
        case .dhuha:
            return [0x176580, 0x2A86A0]
        case .dhuhr:
            return [0x0F5DA6, 0x1A7CC8]
        case .asr:
            return [0x6E4710, 0xA86D1C]
        case .maghrib:
            return [0x4A2163, 0xB53C72]
        case .isha:
            return [0x0B1238, 0x2A3F85]
        }
    }

    private static func rgb(_ hex: Int) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
