//
//  TajweedColors.swift
//  hidayah-app
//

import SwiftUI
import UIKit

extension TajweedSwatch {
    /// The Mushaf page fonts' own colours, from their light and dark
    /// palettes, so the List mode and the Mushaf colour rules alike.
    var color: Color {
        switch self {
        case .maddNecessary:
            return Self.adaptive(light: 0xB50000, dark: 0xE30000)
        case .maddObligatory:
            return Self.adaptive(light: 0xF40000, dark: 0xFF5E8E)
        case .maddPermissible:
            return Self.adaptive(light: 0xFF7B00, dark: 0xFF8E3B)
        case .maddNatural:
            return Self.adaptive(light: 0xCE9E00, dark: 0xFFC1E0)
        case .ghunnah:
            return Self.adaptive(light: 0x09B000, dark: 0x26B55D)
        case .qalqalah:
            return Self.adaptive(light: 0x2FADFF, dark: 0x00DEFF)
        case .heavyLetters:
            return Self.adaptive(light: 0x3F48E6, dark: 0x3C84D5)
        case .notPronounced:
            return Self.adaptive(light: 0xA5A5A5, dark: 0x9D9999)
        }
    }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(
            uiColor: UIColor { traits in
                rgb(traits.userInterfaceStyle == .dark ? dark : light)
            }
        )
    }

    private static func rgb(_ hex: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension TajweedLegendItem {
    var color: Color {
        swatch.color
    }
}

extension TajweedText {
    /// The ayah in `font`, coloured as the Mushaf colours it.
    func attributed(font: Font) -> AttributedString {
        var result = AttributedString()
        for run in colorRuns {
            var part = AttributedString(run.text)
            part.font = font
            if let swatch = run.swatch {
                part.foregroundColor = swatch.color
            }
            result += part
        }
        return result
    }
}

/// The colour key: a dot for each colour and the names of the rules that
/// share it.
struct TajweedLegendView: View {
    /// Heavy letters are coloured in the Mushaf only.
    var includesHeavyLetters = false

    private var rows: [(swatch: TajweedSwatch, items: [TajweedLegendItem])] {
        let items = TajweedLegendItem.items(includingHeavyLetters: includesHeavyLetters)
        return TajweedSwatch.allCases.compactMap { swatch in
            let shared = items.filter { $0.swatch == swatch }
            return shared.isEmpty ? nil : (swatch, shared)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(rows, id: \.swatch) { row in
                entry(row.swatch, row.items)
            }
        }
    }

    private func entry(_ swatch: TajweedSwatch, _ items: [TajweedLegendItem]) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Circle()
                .fill(swatch.color)
                .frame(width: 10, height: 10)

            Text(
                items
                    .map { NSLocalizedString($0.titleKey, comment: "") }
                    .joined(separator: ", ")
            )
            .font(.system(size: 12))
            .foregroundColor(.title)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
