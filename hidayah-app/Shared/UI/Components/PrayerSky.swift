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
        switch prayer {
        case .fajr:
            return [rgb(0x1E2A6B), rgb(0x6A5BA8)]
        case .sunrise:
            return [rgb(0x9A4A16), rgb(0xBF6A26)]
        case .israk:
            return [rgb(0x8A5312), rgb(0xA8742A)]
        case .dhuha:
            return [rgb(0x176580), rgb(0x2A86A0)]
        case .dhuhr:
            return [rgb(0x0F5DA6), rgb(0x1A7CC8)]
        case .asr:
            return [rgb(0x6E4710), rgb(0xA86D1C)]
        case .maghrib:
            return [rgb(0x4A2163), rgb(0xB53C72)]
        case .isha:
            return [rgb(0x0B1238), rgb(0x2A3F85)]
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
