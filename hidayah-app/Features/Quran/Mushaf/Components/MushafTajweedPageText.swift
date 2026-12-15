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

/// Where everything on a page goes at one size: each word's glyph line and
/// box, and each surah title's band. Drawing and touch share it, so a
/// highlighted ayah sits exactly on its words.
struct MushafPageTextLayout {
    typealias Ayah = MushafLayout.AyahReference

    struct PlacedWord {
        let line: CTLine
        /// Where the glyph line's baseline starts.
        let origin: CGPoint
        /// The word's box, as tall as its row.
        let frame: CGRect
        /// Nil for the bismillah, which belongs to no ayah on the page.
        let ayah: Ayah?
        let row: Int
    }

    struct Title {
        let surah: Int
        let frame: CGRect
    }

    private(set) var words: [PlacedWord] = []
    private(set) var titles: [Title] = []
    /// The space between words, which highlights spread into.
    private(set) var gap: CGFloat = 0

    init(
        lines: [MushafTajweedLine],
        endsSurah: [Bool],
        centresLines: Bool,
        bismillah: [MushafTajweedLine.Word],
        size: CGSize,
        color: CGColor,
        font: (CGFloat) -> CTFont?,
        bismillahFont: (CGFloat) -> CTFont?
    ) {
        guard size.width > 0, size.height > 0 else { return }
        let rowHeight = size.height / CGFloat(MushafTajweedLines.linesPerPage)
        let fontSize = size.width / MushafTajweedPageText.fullLineEms
        let top = CGFloat(MushafTajweedLines.linesPerPage - lines.count) / 2 * rowHeight
        gap = MushafTajweedPageText.naturalGapEms * fontSize

        for (index, line) in lines.enumerated() {
            let row = CGRect(
                x: 0,
                y: top + CGFloat(index) * rowHeight,
                width: size.width,
                height: rowHeight
            )

            switch line {
            case .words(let lineWords):
                place(
                    lineWords,
                    row: index,
                    in: row,
                    font: font,
                    fontSize: fontSize,
                    color: color,
                    justified: !centresLines,
                    endsSurah: endsSurah.indices.contains(index) && endsSurah[index],
                    belongsToAyah: true
                )
            case .bismillah:
                place(
                    bismillah,
                    row: index,
                    in: row,
                    font: bismillahFont,
                    fontSize: fontSize,
                    color: color,
                    justified: false,
                    endsSurah: false,
                    belongsToAyah: false
                )
            case .surahTitle(let surah):
                titles.append(Title(surah: surah, frame: row))
            }
        }
    }

    /// The ayah under `point`: the word there, or the nearest word on that
    /// row, so the gaps between words count too.
    func ayah(at point: CGPoint) -> Ayah? {
        let onRow = words.filter {
            $0.ayah != nil && $0.frame.minY <= point.y && point.y < $0.frame.maxY
        }
        guard let nearest = onRow.min(by: {
            distance($0.frame, point.x) < distance($1.frame, point.x)
        }), distance(nearest.frame, point.x) <= gap * 2 else {
            return nil
        }
        return nearest.ayah
    }

    /// The ayah's words, one box per row they run across.
    func highlightFrames(for ayah: Ayah) -> [CGRect] {
        let rows = Dictionary(grouping: words.filter { $0.ayah == ayah }, by: \.row)
        return rows.keys.sorted().compactMap { row in
            guard let frames = rows[row]?.map(\.frame), let first = frames.first else {
                return nil
            }
            let union = frames.dropFirst().reduce(first) { $0.union($1) }
            return union.insetBy(dx: -gap / 2, dy: union.height * 0.06)
        }
    }

    /// The end-of-ayah marker's box, where the ayah's marks go.
    func endMarkerFrame(for ayah: Ayah) -> CGRect? {
        words.last { $0.ayah == ayah }?.frame
    }

    /// The ayahs with words on the page, in reading order.
    var ayahs: [Ayah] {
        var seen = Set<Ayah>()
        return words.compactMap(\.ayah).filter { seen.insert($0).inserted }
    }

    private func distance(_ frame: CGRect, _ x: CGFloat) -> CGFloat {
        x < frame.minX ? frame.minX - x : max(x - frame.maxX, 0)
    }

    /// Sets the words' lines, their baselines centred in the row.
    private mutating func place(
        _ lineWords: [MushafTajweedLine.Word],
        row index: Int,
        in row: CGRect,
        font makeFont: (CGFloat) -> CTFont?,
        fontSize: CGFloat,
        color: CGColor,
        justified: Bool,
        endsSurah: Bool,
        belongsToAyah: Bool
    ) {
        guard !lineWords.isEmpty, let font = makeFont(fontSize) else { return }

        let measured = lineWords.map { Self.line($0.glyphs, font: font, color: color) }
        let widths = measured.map { CGFloat(CTLineGetTypographicBounds($0, nil, nil, nil)) }
        let naturalGap = MushafTajweedPageText.naturalGapEms * fontSize
        let natural = widths.reduce(0, +) + naturalGap * CGFloat(lineWords.count - 1)
        let stretches = justified
            && (!endsSurah || natural >= row.width * MushafTajweedPageText.centredBelow)

        let placement = MushafTajweedLineLayout.place(
            widths: widths,
            in: row.width,
            justified: stretches,
            naturalGap: naturalGap
        )

        var lines = measured
        var drawnFont = font
        if placement.scale < 1, let smaller = makeFont(fontSize * placement.scale) {
            drawnFont = smaller
            lines = lineWords.map { Self.line($0.glyphs, font: smaller, color: color) }
        }

        let ascent = CTFontGetAscent(drawnFont)
        let descent = CTFontGetDescent(drawnFont)
        let baseline = row.midY + (ascent - descent) / 2

        for (offset, word) in lineWords.enumerated() {
            let x = row.minX + placement.origins[offset]
            words.append(
                PlacedWord(
                    line: lines[offset],
                    origin: CGPoint(x: x, y: baseline),
                    frame: CGRect(
                        x: x,
                        y: row.minY,
                        width: widths[offset] * placement.scale,
                        height: row.height
                    ),
                    ayah: belongsToAyah ? Ayah(surah: word.surah, ayah: word.ayah) : nil,
                    row: index
                )
            )
        }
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

/// A tajweed Mushaf page set in its colour font, in place of the page
/// image and at its size: 15 lines from the top, or on pages 1 and 2 their
/// 8 lines in the middle, as printed.
///
/// An ayah can be highlighted behind its words, and marked above its end
/// marker when it is bookmarked or has a note. A long press picks the ayah
/// under the finger.
struct MushafTajweedPageText: View {
    typealias Ayah = MushafLayout.AyahReference

    let lines: [MushafTajweedLine]
    /// Whether each line is a surah's last.
    let endsSurah: [Bool]
    /// Pages 1 and 2 centre every line.
    let centresLines: Bool
    let bismillah: [MushafTajweedLine.Word]
    let font: (CGFloat) -> CTFont?
    let bismillahFont: (CGFloat) -> CTFont?
    /// The ayah drawn with a highlight behind it.
    var highlighted: Ayah?
    var bookmarked: Set<Ayah> = []
    var noted: Set<Ayah> = []
    /// Called with the ayah under a long press.
    var onLongPress: ((Ayah) -> Void)?

    @Environment(\.colorScheme) private var colorScheme
    @State private var size: CGSize = .zero

    /// The glyph width, in ems, of a full line: about the widest 1% of lines
    /// across the Mushaf, which the rest stretch to.
    static let fullLineEms: CGFloat = 18.1
    /// Space between words on a centred line, in ems.
    static let naturalGapEms: CGFloat = 0.15
    /// A surah's last line shorter than this share of the width is centred.
    static let centredBelow: CGFloat = 0.8

    var body: some View {
        let canvas = Canvas { context, size in
            draw(in: &context, layout: layout(size: size))
        }

        if let onLongPress {
            canvas
                .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
                .mushafLongPress { point in
                    if let ayah = layout(size: size).ayah(at: point) {
                        onLongPress(ayah)
                    }
                }
        } else {
            canvas
        }
    }

    private func layout(size: CGSize) -> MushafPageTextLayout {
        MushafPageTextLayout(
            lines: lines,
            endsSurah: endsSurah,
            centresLines: centresLines,
            bismillah: bismillah,
            size: size,
            color: textColor,
            font: font,
            bismillahFont: bismillahFont
        )
    }

    private func draw(in context: inout GraphicsContext, layout: MushafPageTextLayout) {
        guard layout.words.count + layout.titles.count > 0 else { return }

        if let highlighted {
            for frame in layout.highlightFrames(for: highlighted) {
                let shape = RoundedRectangle(cornerRadius: frame.height * 0.18, style: .continuous)
                context.fill(shape.path(in: frame), with: .color(.lightGreen.opacity(0.22)))
            }
        }

        for title in layout.titles {
            drawTitle(title.surah, in: title.frame, context: &context)
        }

        context.withCGContext { cg in
            for word in layout.words {
                cg.saveGState()
                cg.textMatrix = .identity
                cg.translateBy(x: word.origin.x, y: word.origin.y)
                cg.scaleBy(x: 1, y: -1)
                CTLineDraw(word.line, cg)
                cg.restoreGState()
            }
        }

        drawMarks(in: &context, layout: layout)
    }

    /// A small bookmark or note sign above each marked ayah's end marker.
    private func drawMarks(in context: inout GraphicsContext, layout: MushafPageTextLayout) {
        guard !bookmarked.isEmpty || !noted.isEmpty else { return }

        for ayah in layout.ayahs {
            var symbols: [String] = []
            if bookmarked.contains(ayah) { symbols.append("bookmark.fill") }
            if noted.contains(ayah) { symbols.append("note.text") }
            guard !symbols.isEmpty, let marker = layout.endMarkerFrame(for: ayah) else { continue }

            let side = marker.height * 0.22
            let step = side * 1.3
            var x = marker.midX - step * CGFloat(symbols.count - 1) / 2
            for symbol in symbols {
                context.draw(
                    Text(Image(systemName: symbol))
                        .font(.system(size: side, weight: .semibold))
                        .foregroundColor(.mushafGold),
                    at: CGPoint(x: x, y: marker.minY + side * 0.5)
                )
                x += step
            }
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
}
