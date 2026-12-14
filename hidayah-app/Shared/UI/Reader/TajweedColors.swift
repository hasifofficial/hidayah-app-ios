//
//  TajweedColors.swift
//  hidayah-app
//

import SwiftUI
import UIKit

extension TajweedLegendItem {
    /// The common tajweed colour scheme, lightened in dark mode so the
    /// dark blues and purples stay readable.
    var color: Color {
        switch self {
        case .ghunnah:
            return Self.adaptive(light: 0xFF7E1E, dark: 0xFF9A4D)
        case .ikhfa:
            return Self.adaptive(light: 0x9400A8, dark: 0xD35BE8)
        case .ikhfaShafawi:
            return Self.adaptive(light: 0xD500B7, dark: 0xF25AD9)
        case .idghamWithGhunnah:
            return Self.adaptive(light: 0x169777, dark: 0x3CC9A3)
        case .idghamWithoutGhunnah:
            return Self.adaptive(light: 0x169200, dark: 0x4CC93A)
        case .idghamShafawi:
            return Self.adaptive(light: 0x58B800, dark: 0x7FD62E)
        case .iqlab:
            return Self.adaptive(light: 0x26BFFD, dark: 0x5CD0FF)
        case .qalqalah:
            return Self.adaptive(light: 0xDD0008, dark: 0xFF5A5F)
        case .maddNatural:
            return Self.adaptive(light: 0x537FFF, dark: 0x7D9FFF)
        case .maddPermissible:
            return Self.adaptive(light: 0x4050FF, dark: 0x7783FF)
        case .maddObligatory:
            return Self.adaptive(light: 0x2144C1, dark: 0x5B7BEA)
        case .maddNecessary:
            return Self.adaptive(light: 0x000EBC, dark: 0x4E5BFF)
        case .notPronounced:
            return Self.adaptive(light: 0xAAAAAA, dark: 0x7A7A7A)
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

extension TajweedText {
    /// The ayah in `font`, each rule's letters in its colour and the rest
    /// in the text's own colour.
    func attributed(font: Font) -> AttributedString {
        var result = AttributedString()
        for run in runs {
            var part = AttributedString(run.text)
            part.font = font
            if let rule = run.rule {
                part.foregroundColor = rule.legendItem.color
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
