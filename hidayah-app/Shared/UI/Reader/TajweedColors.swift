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

/// The colour key: a dot and the rule's name for each colour, two to a
/// row.
struct TajweedLegendView: View {
    private static let rows: [[TajweedLegendItem]] = stride(
        from: 0,
        to: TajweedLegendItem.allCases.count,
        by: 2
    ).map { start in
        Array(TajweedLegendItem.allCases[start..<min(start + 2, TajweedLegendItem.allCases.count)])
    }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            ForEach(Self.rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { item in
                        entry(item)
                    }
                }
            }
        }
    }

    private func entry(_ item: TajweedLegendItem) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(item.color)
                .frame(width: 10, height: 10)

            Text(NSLocalizedString(item.titleKey, comment: ""))
                .font(.system(size: 12))
                .foregroundColor(.title)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
