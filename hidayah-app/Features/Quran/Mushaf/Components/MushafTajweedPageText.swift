//
//  MushafTajweedPageText.swift
//  hidayah-app
//

import CoreText
import SwiftUI

/// Where the words of a line go: right to left, stretched to the full
/// width like print, or centred.
enum MushafTajweedLineLayout {
    struct Placement: Equatable {
        /// How much the line's font shrinks to fit, 1 when it fits.
        let scale: CGFloat
        /// Each word's left edge, in reading order.
        let origins: [CGFloat]
    }

    /// `widths` are the words' widths in reading order at full size.
    /// A justified line spreads its words across `width`; any line too
    /// wide for it shrinks, with `naturalGap` between words.
    static func place(
        widths: [CGFloat],
        in width: CGFloat,
        justified: Bool,
        naturalGap: CGFloat
    ) -> Placement {
        let total = widths.reduce(0, +)
        let gaps = CGFloat(max(widths.count - 1, 0))

        var scale: CGFloat = 1
        var gap = naturalGap
        if total + naturalGap * gaps > width, total > 0 {
            scale = width / (total + naturalGap * gaps)
            gap = naturalGap * scale
        } else if justified, gaps > 0 {
            gap = (width - total) / gaps
        }

        let lineWidth = total * scale + gap * gaps
        // The first word sits at the right edge of the line.
        var x = (width + lineWidth) / 2
        let origins = widths.map { wordWidth -> CGFloat in
            x -= wordWidth * scale
            let origin = x
            x -= gap
            return origin
        }
        return Placement(scale: scale, origins: origins)
    }
}

/// A tajweed Mushaf page set in its colour font, in place of the page
/// image and at its size: 15 lines from the top, or on pages 1 and 2 their
/// 8 lines in the middle, as printed.
struct MushafTajweedPageText: View {
    let lines: [MushafTajweedLine]
    /// Whether each line is a surah's last.
    let endsSurah: [Bool]
    /// Pages 1 and 2 centre every line.
    let centresLines: Bool
    let bismillah: [MushafTajweedLine.Word]
    let font: (CGFloat) -> CTFont?
    let bismillahFont: (CGFloat) -> CTFont?

    @Environment(\.colorScheme) private var colorScheme

    /// The glyph width, in ems, of a full line: about the widest 1% of lines
    /// across the Mushaf, which the rest stretch to.
    static let fullLineEms: CGFloat = 18.1
    /// Space between words on a centred line, in ems.
    static let naturalGapEms: CGFloat = 0.15
    /// A surah's last line shorter than this share of the width is centred.
    static let centredBelow: CGFloat = 0.8

    var body: some View {
        Canvas { context, size in
            draw(in: &context, size: size)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let rowHeight = size.height / CGFloat(MushafTajweedLines.linesPerPage)
        let fontSize = size.width / Self.fullLineEms
        let top = CGFloat(MushafTajweedLines.linesPerPage - lines.count) / 2 * rowHeight
        let color = textColor

        var texts: [(line: CTLine, origin: CGPoint)] = []

        for (index, line) in lines.enumerated() {
            let row = CGRect(
                x: 0,
                y: top + CGFloat(index) * rowHeight,
                width: size.width,
                height: rowHeight
            )

            switch line {
            case .words(let words):
                texts += place(
                    words,
                    font: font,
                    fontSize: fontSize,
                    color: color,
                    in: row,
                    justified: !centresLines,
                    endsSurah: endsSurah.indices.contains(index) && endsSurah[index]
                )
            case .bismillah:
                texts += place(
                    bismillah,
                    font: bismillahFont,
                    fontSize: fontSize,
                    color: color,
                    in: row,
                    justified: false,
                    endsSurah: false
                )
            case .surahTitle(let surah):
                drawTitle(surah, in: row, context: &context)
            }
        }

        context.withCGContext { cg in
            for text in texts {
                cg.saveGState()
                cg.textMatrix = .identity
                cg.translateBy(x: text.origin.x, y: text.origin.y)
                cg.scaleBy(x: 1, y: -1)
                CTLineDraw(text.line, cg)
                cg.restoreGState()
            }
        }
    }

    /// The words' lines and where each is drawn, its baseline centred in
    /// the row.
    private func place(
        _ words: [MushafTajweedLine.Word],
        font makeFont: (CGFloat) -> CTFont?,
        fontSize: CGFloat,
        color: CGColor,
        in row: CGRect,
        justified: Bool,
        endsSurah: Bool
    ) -> [(line: CTLine, origin: CGPoint)] {
        guard !words.isEmpty, let font = makeFont(fontSize) else { return [] }

        let measured = words.map { Self.line($0.glyphs, font: font, color: color) }
        let widths = measured.map { CGFloat(CTLineGetTypographicBounds($0, nil, nil, nil)) }
        let natural = widths.reduce(0, +)
            + Self.naturalGapEms * fontSize * CGFloat(words.count - 1)
        let stretches = justified
            && (!endsSurah || natural >= row.width * Self.centredBelow)

        let placement = MushafTajweedLineLayout.place(
            widths: widths,
            in: row.width,
            justified: stretches,
            naturalGap: Self.naturalGapEms * fontSize
        )

        var lines = measured
        var drawnFont = font
        if placement.scale < 1, let smaller = makeFont(fontSize * placement.scale) {
            drawnFont = smaller
            lines = words.map { Self.line($0.glyphs, font: smaller, color: color) }
        }

        let ascent = CTFontGetAscent(drawnFont)
        let descent = CTFontGetDescent(drawnFont)
        let baseline = row.midY + (ascent - descent) / 2

        return zip(lines, placement.origins).map { line, x in
            (line, CGPoint(x: row.minX + x, y: baseline))
        }
    }

    /// The surah's calligraphic name in a gold band with a star at each
    /// end, like the title panels of a printed Mushaf.
    private func drawTitle(_ surah: Int, in row: CGRect, context: inout GraphicsContext) {
        let band = row.insetBy(dx: 0, dy: row.height * 0.1)
        let shape = RoundedRectangle(cornerRadius: band.height * 0.2, style: .continuous)

        context.fill(shape.path(in: band), with: .color(.mushafGold.opacity(0.1)))
        context.stroke(shape.path(in: band), with: .color(.mushafGold), lineWidth: 1.2)
        context.stroke(
            shape.path(in: band.insetBy(dx: 3, dy: 3)),
            with: .color(.mushafGold.opacity(0.45)),
            lineWidth: 0.6
        )

        let starSide = band.height * 0.56
        for x in [band.minX + band.height * 0.5, band.maxX - band.height * 0.5] {
            let star = CGRect(
                x: x - starSide / 2,
                y: band.midY - starSide / 2,
                width: starSide,
                height: starSide
            )
            context.stroke(MushafStarShape().path(in: star), with: .color(.lightGreen), lineWidth: 1)
        }

        if let ligature = Font.surahNameLigature(for: surah) {
            context.draw(
                Text(ligature)
                    .font(.surahNameFont(size: band.height * 0.7))
                    .foregroundColor(.mushafGold),
                at: CGPoint(x: band.midX, y: band.midY)
            )
        }
    }

    private var textColor: CGColor {
        UIColor.label
            .resolvedColor(with: UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light))
            .cgColor
    }

    private static func line(_ glyphs: String, font: CTFont, color: CGColor) -> CTLine {
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color
        ]
        return CTLineCreateWithAttributedString(
            NSAttributedString(string: glyphs, attributes: attributes)
        )
    }
}
