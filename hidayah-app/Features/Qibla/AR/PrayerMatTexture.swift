//
//  PrayerMatTexture.swift
//  hidayah-app
//

import CoreGraphics
import UIKit

/// Draws the prayer mat laid in the AR Qibla view. The top of each image is
/// the head of the mat, with the mihrab arch, and faces the Qibla.
///
/// Besides the colour image it builds the surface maps a woven rug needs to
/// look real under AR lighting: a normal map for the weave and the raised
/// embroidery, and roughness and metallic maps so the gold thread catches
/// the light while the pile stays matte.
enum PrayerMatTexture {
    /// Mat proportions, width over length.
    static let aspectRatio: CGFloat = 0.6

    struct Maps {
        let color: CGImage
        let normal: CGImage
        let roughness: CGImage
        let metallic: CGImage
    }

    /// Design space: every drawing is laid out on a 600 × 1000 grid and
    /// scaled to the image size.
    private static let designWidth: CGFloat = 600
    private static let designHeight: CGFloat = 1000

    static func makeMaps(colorWidth: Int = 1024, mapWidth: Int = 512) -> Maps? {
        guard let color = render(width: colorWidth, palette: .color),
              let height = render(width: mapWidth, palette: .height),
              let surface = SurfaceMaps(heightImage: height) else {
            return nil
        }
        return Maps(
            color: color,
            normal: surface.normal,
            roughness: surface.roughness,
            metallic: surface.metallic
        )
    }

    /// A soft, rounded shadow to sit under the mat, darkest in the middle.
    static func shadowImage(size: CGSize = CGSize(width: 256, height: 400)) -> CGImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            let steps = 24
            let maxInset = min(size.width, size.height) * 0.22
            for step in 0..<steps {
                let progress = CGFloat(step) / CGFloat(steps - 1)
                let inset = maxInset * (1 - progress)
                let rect = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
                cg.setFillColor(UIColor(white: 0, alpha: 0.045).cgColor)
                cg.addPath(UIBezierPath(roundedRect: rect, cornerRadius: inset + 8).cgPath)
                cg.fillPath()
            }
        }
        return image.cgImage
    }

    // MARK: Palette

    /// The colours to draw with. The height palette paints raised thread
    /// light and the flat pile black, so the same drawing doubles as a
    /// height map for the surface maps.
    private struct Palette {
        let pile: UIColor
        let field: UIColor
        let fieldGlow: UIColor
        let border: UIColor
        let gold: UIColor
        let cream: UIColor
        let accent: UIColor
        let isHeight: Bool

        static let color = Palette(
            pile: UIColor(red: 0.05, green: 0.25, blue: 0.19, alpha: 1),
            field: UIColor(red: 0.08, green: 0.33, blue: 0.25, alpha: 1),
            fieldGlow: UIColor(red: 0.12, green: 0.42, blue: 0.32, alpha: 1),
            border: UIColor(red: 0.04, green: 0.20, blue: 0.15, alpha: 1),
            gold: UIColor(red: 0.83, green: 0.66, blue: 0.29, alpha: 1),
            cream: UIColor(red: 0.93, green: 0.88, blue: 0.76, alpha: 1),
            accent: UIColor(red: 0.55, green: 0.13, blue: 0.14, alpha: 1),
            isHeight: false
        )

        static let height = Palette(
            pile: .black,
            field: .black,
            fieldGlow: .black,
            border: .black,
            gold: .white,
            cream: UIColor(white: 0.55, alpha: 1),
            accent: UIColor(white: 0.35, alpha: 1),
            isHeight: true
        )
    }

    // MARK: Drawing

    private static func render(width: Int, palette: Palette) -> CGImage? {
        let scale = CGFloat(width) / designWidth
        let size = CGSize(width: CGFloat(width), height: (designHeight * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            cg.scaleBy(x: scale, y: scale)
            draw(cg, palette: palette)
        }
        return image.cgImage
    }

    private static func draw(_ cg: CGContext, palette: Palette) {
        var random = SeededRandom(seed: 7)
        let canvas = CGRect(x: 0, y: 0, width: designWidth, height: designHeight)

        fill(canvas, palette.pile, cg)

        // Woven kilim ends, where the fringe is knotted.
        let headEnd = CGRect(x: 0, y: 0, width: designWidth, height: 14)
        let footEnd = CGRect(x: 0, y: designHeight - 14, width: designWidth, height: 14)
        for end in [headEnd, footEnd] {
            fill(end, palette.cream, cg)
            if !palette.isHeight {
                fill(end.insetBy(dx: 0, dy: 5), palette.accent.withAlphaComponent(0.35), cg)
            }
        }

        let outer = CGRect(x: 16, y: 24, width: designWidth - 32, height: designHeight - 48)
        fill(outer, palette.border, cg)
        stroke(outer.insetBy(dx: 2, dy: 2), palette.accent, width: 4, cg)
        stroke(outer.insetBy(dx: 7, dy: 7), palette.gold, width: 2.5, cg)

        let inner = outer.insetBy(dx: 60, dy: 60)
        drawBorderMotifs(between: outer.insetBy(dx: 7, dy: 7), and: inner, palette: palette, cg)

        drawField(in: inner, palette: palette, random: &random, cg)

        stroke(inner, palette.gold, width: 3.5, cg)
        stroke(inner.insetBy(dx: -6, dy: -6), palette.cream, width: 1.5, cg)
        stroke(inner.insetBy(dx: 6, dy: 6), palette.accent, width: 1.5, cg)

        if !palette.isHeight {
            drawWear(in: canvas, random: &random, cg)
            drawWeave(in: canvas, random: &random, cg)
        }
    }

    /// Rosettes and diamonds running round the wide border.
    private static func drawBorderMotifs(
        between outer: CGRect,
        and inner: CGRect,
        palette: Palette,
        _ cg: CGContext
    ) {
        let inset = (inner.minX - outer.minX) / 2
        let band = outer.insetBy(dx: inset, dy: inset)
        let spacing: CGFloat = 52

        // A meandering vine along the band, under the motifs.
        cg.setStrokeColor(palette.gold.withAlphaComponent(palette.isHeight ? 0.6 : 0.55).cgColor)
        cg.setLineWidth(1.6)
        let amplitude: CGFloat = 9
        func vine(from start: CGPoint, to end: CGPoint) {
            let length = hypot(end.x - start.x, end.y - start.y)
            let steps = Int(length / 3)
            let direction = CGPoint(x: (end.x - start.x) / length, y: (end.y - start.y) / length)
            let normal = CGPoint(x: -direction.y, y: direction.x)
            for step in 0...steps {
                let t = CGFloat(step) * 3
                let wave = sin(t / spacing * 2 * .pi) * amplitude
                let point = CGPoint(
                    x: start.x + direction.x * t + normal.x * wave,
                    y: start.y + direction.y * t + normal.y * wave
                )
                step == 0 ? cg.move(to: point) : cg.addLine(to: point)
            }
            cg.strokePath()
        }
        vine(from: CGPoint(x: band.minX, y: band.minY), to: CGPoint(x: band.maxX, y: band.minY))
        vine(from: CGPoint(x: band.minX, y: band.maxY), to: CGPoint(x: band.maxX, y: band.maxY))
        vine(from: CGPoint(x: band.minX, y: band.minY), to: CGPoint(x: band.minX, y: band.maxY))
        vine(from: CGPoint(x: band.maxX, y: band.minY), to: CGPoint(x: band.maxX, y: band.maxY))

        var index = 0
        func motif(at point: CGPoint) {
            if index.isMultiple(of: 2) {
                rosette(at: point, radius: 15, palette: palette, cg)
            } else {
                diamond(at: point, radius: 8, color: palette.cream, cg)
                diamond(at: point, radius: 4, color: palette.accent, cg)
            }
            index += 1
        }

        var x = band.minX
        while x <= band.maxX + 0.5 {
            motif(at: CGPoint(x: x, y: band.minY))
            motif(at: CGPoint(x: x, y: band.maxY))
            x += (band.width) / (band.width / spacing).rounded()
        }
        let verticalStep = band.height / (band.height / spacing).rounded()
        var y = band.minY + verticalStep
        while y < band.maxY - 1 {
            motif(at: CGPoint(x: band.minX, y: y))
            motif(at: CGPoint(x: band.maxX, y: y))
            y += verticalStep
        }
    }

    private static func drawField(
        in field: CGRect,
        palette: Palette,
        random: inout SeededRandom,
        _ cg: CGContext
    ) {
        // The field glows slightly toward the middle, as worn pile does.
        if palette.isHeight {
            fill(field, palette.field, cg)
        } else {
            cg.saveGState()
            cg.clip(to: field)
            let colors = [palette.fieldGlow.cgColor, palette.field.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                let center = CGPoint(x: field.midX, y: field.minY + field.height * 0.45)
                cg.drawRadialGradient(
                    gradient,
                    startCenter: center, startRadius: 0,
                    endCenter: center, endRadius: field.height * 0.62,
                    options: [.drawsAfterEndLocation]
                )
            }
            cg.restoreGState()
        }

        let content = field.insetBy(dx: 16, dy: 16)
        let archBottom = content.minY + content.height * 0.74
        let arch = mihrabPath(in: CGRect(
            x: content.minX + 14,
            y: content.minY + 6,
            width: content.width - 28,
            height: archBottom - content.minY - 6
        ))

        // Spandrels: small flowers filling the corners beside the arch.
        cg.saveGState()
        let spandrels = CGMutablePath()
        spandrels.addRect(CGRect(x: content.minX, y: content.minY, width: content.width, height: archBottom - content.minY))
        spandrels.addPath(arch.cgPath)
        cg.addPath(spandrels)
        cg.clip(using: .evenOdd)
        var row = 0
        var y = content.minY + 10
        while y < archBottom {
            var x = content.minX + (row.isMultiple(of: 2) ? 10 : 23)
            while x < content.maxX {
                smallFlower(at: CGPoint(x: x, y: y), radius: 5, palette: palette, cg)
                x += 26
            }
            y += 22
            row += 1
        }
        cg.restoreGState()

        // A diamond lattice inside the arch.
        cg.saveGState()
        cg.addPath(arch.cgPath)
        cg.clip()
        cg.setStrokeColor(palette.gold.withAlphaComponent(palette.isHeight ? 0.35 : 0.16).cgColor)
        cg.setLineWidth(1.2)
        let step: CGFloat = 34
        var offset = -content.height
        while offset < content.width + content.height {
            cg.move(to: CGPoint(x: content.minX + offset, y: content.minY))
            cg.addLine(to: CGPoint(x: content.minX + offset + content.height, y: content.maxY))
            cg.move(to: CGPoint(x: content.minX + offset, y: content.maxY))
            cg.addLine(to: CGPoint(x: content.minX + offset + content.height, y: content.minY))
            offset += step
        }
        cg.strokePath()
        cg.restoreGState()

        // The arch outline: gold, with a red and cream inner line.
        cg.setLineJoin(.round)
        palette.gold.setStroke()
        arch.lineWidth = 6
        arch.stroke()
        let innerArch = mihrabPath(in: CGRect(
            x: content.minX + 26,
            y: content.minY + 20,
            width: content.width - 52,
            height: archBottom - content.minY - 20
        ))
        palette.accent.setStroke()
        innerArch.lineWidth = 2
        innerArch.stroke()

        drawColumns(left: content.minX + 14, right: content.maxX - 14, top: content.minY + content.height * 0.27, bottom: archBottom, palette: palette, cg)
        drawLamp(centerX: content.midX, top: content.minY + 44, palette: palette, cg)

        // A sill under the arch, then the panel where the feet stand.
        fill(CGRect(x: content.minX + 4, y: archBottom, width: content.width - 8, height: 8), palette.gold, cg)
        drawFootPanel(in: CGRect(
            x: content.minX + 10,
            y: archBottom + 26,
            width: content.width - 20,
            height: content.maxY - archBottom - 36
        ), palette: palette, cg)
    }

    /// A pointed (ogee-like) arch filling `rect`, its apex at the top.
    private static func mihrabPath(in rect: CGRect) -> UIBezierPath {
        let shoulder = rect.minY + rect.height * 0.34
        let apex = CGPoint(x: rect.midX, y: rect.minY)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: shoulder))
        path.addCurve(
            to: apex,
            controlPoint1: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.12),
            controlPoint2: CGPoint(x: rect.midX - rect.width * 0.12, y: rect.minY + rect.height * 0.08)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: shoulder),
            controlPoint1: CGPoint(x: rect.midX + rect.width * 0.12, y: rect.minY + rect.height * 0.08),
            controlPoint2: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.12)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.close()
        return path
    }

    private static func drawColumns(
        left: CGFloat,
        right: CGFloat,
        top: CGFloat,
        bottom: CGFloat,
        palette: Palette,
        _ cg: CGContext
    ) {
        for x in [left + 20, right - 20] {
            let shaft = CGRect(x: x - 4, y: top + 14, width: 8, height: bottom - top - 22)
            fill(shaft, palette.cream, cg)
            // Twisted bands down the shaft.
            var y = shaft.minY + 6
            while y < shaft.maxY {
                fill(CGRect(x: shaft.minX, y: y, width: shaft.width, height: 2.5), palette.accent, cg)
                y += 12
            }
            fill(CGRect(x: x - 10, y: top, width: 20, height: 14), palette.gold, cg)
            fill(CGRect(x: x - 10, y: bottom - 10, width: 20, height: 10), palette.gold, cg)
        }
    }

    private static func drawLamp(centerX: CGFloat, top: CGFloat, palette: Palette, _ cg: CGContext) {
        cg.setStrokeColor(palette.gold.cgColor)
        cg.setLineWidth(2)
        cg.move(to: CGPoint(x: centerX, y: top))
        cg.addLine(to: CGPoint(x: centerX, y: top + 90))
        cg.strokePath()

        let bodyTop = top + 90
        let lamp = UIBezierPath()
        lamp.move(to: CGPoint(x: centerX - 24, y: bodyTop))
        lamp.addLine(to: CGPoint(x: centerX + 24, y: bodyTop))
        lamp.addCurve(
            to: CGPoint(x: centerX, y: bodyTop + 62),
            controlPoint1: CGPoint(x: centerX + 40, y: bodyTop + 24),
            controlPoint2: CGPoint(x: centerX + 14, y: bodyTop + 48)
        )
        lamp.addCurve(
            to: CGPoint(x: centerX - 24, y: bodyTop),
            controlPoint1: CGPoint(x: centerX - 14, y: bodyTop + 48),
            controlPoint2: CGPoint(x: centerX - 40, y: bodyTop + 24)
        )
        lamp.close()
        palette.gold.setFill()
        lamp.fill()
        fill(CGRect(x: centerX - 16, y: bodyTop + 14, width: 32, height: 4), palette.accent, cg)
        diamond(at: CGPoint(x: centerX, y: bodyTop + 32), radius: 6, color: palette.cream, cg)
    }

    private static func drawFootPanel(in panel: CGRect, palette: Palette, _ cg: CGContext) {
        stroke(panel, palette.gold, width: 3, cg)
        stroke(panel.insetBy(dx: 6, dy: 6), palette.accent, width: 1.5, cg)

        let count = 3
        let spacing = panel.width / CGFloat(count)
        let radius = min(spacing, panel.height) * 0.34
        for index in 0..<count {
            let center = CGPoint(x: panel.minX + spacing * (CGFloat(index) + 0.5), y: panel.midY)
            octagram(at: center, radius: radius, palette: palette, cg)
        }
        for index in 1..<count {
            let point = CGPoint(x: panel.minX + spacing * CGFloat(index), y: panel.midY)
            diamond(at: point, radius: 6, color: palette.cream, cg)
        }
    }

    // MARK: Motifs

    private static func rosette(at center: CGPoint, radius: CGFloat, palette: Palette, _ cg: CGContext) {
        cg.saveGState()
        cg.translateBy(x: center.x, y: center.y)
        palette.gold.setFill()
        for petal in 0..<8 {
            cg.saveGState()
            cg.rotate(by: CGFloat(petal) * .pi / 4)
            cg.fillEllipse(in: CGRect(x: -radius * 0.22, y: -radius, width: radius * 0.44, height: radius))
            cg.restoreGState()
        }
        palette.accent.setFill()
        cg.fillEllipse(in: CGRect(x: -radius * 0.38, y: -radius * 0.38, width: radius * 0.76, height: radius * 0.76))
        palette.cream.setFill()
        cg.fillEllipse(in: CGRect(x: -radius * 0.16, y: -radius * 0.16, width: radius * 0.32, height: radius * 0.32))
        cg.restoreGState()
    }

    private static func smallFlower(at center: CGPoint, radius: CGFloat, palette: Palette, _ cg: CGContext) {
        palette.gold.withAlphaComponent(palette.isHeight ? 0.8 : 0.7).setFill()
        for angle in stride(from: CGFloat(0), to: 2 * .pi, by: .pi / 2) {
            let petal = CGPoint(x: center.x + cos(angle) * radius * 0.6, y: center.y + sin(angle) * radius * 0.6)
            cg.fillEllipse(in: CGRect(x: petal.x - radius * 0.35, y: petal.y - radius * 0.35, width: radius * 0.7, height: radius * 0.7))
        }
        palette.accent.setFill()
        cg.fillEllipse(in: CGRect(x: center.x - radius * 0.3, y: center.y - radius * 0.3, width: radius * 0.6, height: radius * 0.6))
    }

    private static func octagram(at center: CGPoint, radius: CGFloat, palette: Palette, _ cg: CGContext) {
        cg.saveGState()
        cg.translateBy(x: center.x, y: center.y)
        palette.gold.setFill()
        let side = radius * 1.42
        for angle in [CGFloat(0), .pi / 4] {
            cg.saveGState()
            cg.rotate(by: angle)
            cg.fill(CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
            cg.restoreGState()
        }
        palette.border.setFill()
        cg.fillEllipse(in: CGRect(x: -radius * 0.62, y: -radius * 0.62, width: radius * 1.24, height: radius * 1.24))
        cg.restoreGState()
        rosette(at: center, radius: radius * 0.5, palette: palette, cg)
    }

    private static func diamond(at point: CGPoint, radius: CGFloat, color: UIColor, _ cg: CGContext) {
        color.setFill()
        cg.move(to: CGPoint(x: point.x, y: point.y - radius))
        cg.addLine(to: CGPoint(x: point.x + radius, y: point.y))
        cg.addLine(to: CGPoint(x: point.x, y: point.y + radius))
        cg.addLine(to: CGPoint(x: point.x - radius, y: point.y))
        cg.closePath()
        cg.fillPath()
    }

    // MARK: Texture

    /// Uneven dye and pile wear: soft light and dark patches, and darker
    /// edges where the rug is handled less.
    private static func drawWear(in rect: CGRect, random: inout SeededRandom, _ cg: CGContext) {
        for _ in 0..<220 {
            let radius = random.next(in: 18...70)
            let center = CGPoint(x: random.next(in: rect.minX...rect.maxX), y: random.next(in: rect.minY...rect.maxY))
            let shade = random.next(in: 0...1) > 0.5 ? UIColor.white : UIColor.black
            cg.setFillColor(shade.withAlphaComponent(random.next(in: 0.012...0.03)).cgColor)
            cg.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        }

        let colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.22).cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.55, 1]) {
            let center = CGPoint(x: rect.midX, y: rect.midY)
            cg.saveGState()
            cg.translateBy(x: center.x, y: center.y)
            cg.scaleBy(x: rect.width / rect.height, y: 1)
            cg.drawRadialGradient(
                gradient,
                startCenter: .zero, startRadius: 0,
                endCenter: .zero, endRadius: rect.height * 0.62,
                options: [.drawsAfterEndLocation]
            )
            cg.restoreGState()
        }
    }

    /// Fine warp and weft lines so the surface reads as woven, not printed.
    private static func drawWeave(in rect: CGRect, random: inout SeededRandom, _ cg: CGContext) {
        cg.setLineWidth(0.7)
        var y = rect.minY
        while y < rect.maxY {
            let light = random.next(in: 0...1) > 0.5
            cg.setStrokeColor((light ? UIColor.white : UIColor.black).withAlphaComponent(random.next(in: 0.03...0.08)).cgColor)
            cg.move(to: CGPoint(x: rect.minX, y: y))
            cg.addLine(to: CGPoint(x: rect.maxX, y: y))
            cg.strokePath()
            y += 1.6
        }
        var x = rect.minX
        while x < rect.maxX {
            cg.setStrokeColor(UIColor.black.withAlphaComponent(random.next(in: 0.015...0.04)).cgColor)
            cg.move(to: CGPoint(x: x, y: rect.minY))
            cg.addLine(to: CGPoint(x: x, y: rect.maxY))
            cg.strokePath()
            x += 2.2
        }
    }

    private static func fill(_ rect: CGRect, _ color: UIColor, _ cg: CGContext) {
        cg.setFillColor(color.cgColor)
        cg.fill(rect)
    }

    private static func stroke(_ rect: CGRect, _ color: UIColor, width: CGFloat, _ cg: CGContext) {
        cg.setStrokeColor(color.cgColor)
        cg.setLineWidth(width)
        cg.stroke(rect)
    }
}

// MARK: - Surface maps

/// Turns the height drawing into normal, roughness and metallic maps.
private struct SurfaceMaps {
    let normal: CGImage
    let roughness: CGImage
    let metallic: CGImage

    /// How strongly the embroidery stands out of the pile.
    private static let reliefStrength: Float = 2.5
    /// Height of the fine weave ripple added everywhere.
    private static let weaveAmplitude: Float = 0.05
    /// Weave period in map pixels.
    private static let weavePeriod: Float = 3.5

    init?(heightImage: CGImage) {
        let width = heightImage.width
        let height = heightImage.height
        guard let heights = Self.grayscale(heightImage) else { return nil }

        let count = width * height
        var field = [Float](repeating: 0, count: count)
        let frequency = 2 * Float.pi / Self.weavePeriod
        for y in 0..<height {
            for x in 0..<width {
                let weave = sin(Float(x) * frequency) * sin(Float(y) * frequency) * Self.weaveAmplitude
                field[y * width + x] = Float(heights[y * width + x]) / 255 + weave
            }
        }

        var normals = [UInt8](repeating: 0, count: count * 4)
        var roughness = [UInt8](repeating: 0, count: count)
        var metallic = [UInt8](repeating: 0, count: count)
        for y in 0..<height {
            let up = max(y - 1, 0)
            let down = min(y + 1, height - 1)
            for x in 0..<width {
                let left = max(x - 1, 0)
                let right = min(x + 1, width - 1)
                let dx = (field[y * width + right] - field[y * width + left]) * Self.reliefStrength
                let dy = (field[down * width + x] - field[up * width + x]) * Self.reliefStrength
                // Image rows run downward, the texture's v upward, so flip y.
                var normal = SIMD3<Float>(-dx, dy, 1)
                normal /= (normal.x * normal.x + normal.y * normal.y + normal.z * normal.z).squareRoot()

                let index = y * width + x
                normals[index * 4] = UInt8((normal.x * 0.5 + 0.5) * 255)
                normals[index * 4 + 1] = UInt8((normal.y * 0.5 + 0.5) * 255)
                normals[index * 4 + 2] = UInt8((normal.z * 0.5 + 0.5) * 255)
                normals[index * 4 + 3] = 255

                let thread = Float(heights[index]) / 255
                // Pile is matte; gold thread is smoother and metallic.
                roughness[index] = UInt8((0.95 - 0.5 * thread) * 255)
                metallic[index] = UInt8(max(0, (thread - 0.7) / 0.3) * 0.75 * 255)
            }
        }

        guard let normal = Self.image(rgba: normals, width: width, height: height),
              let roughnessImage = Self.image(gray: roughness, width: width, height: height),
              let metallicImage = Self.image(gray: metallic, width: width, height: height) else {
            return nil
        }
        self.normal = normal
        self.roughness = roughnessImage
        self.metallic = metallicImage
    }

    private static func grayscale(_ image: CGImage) -> [UInt8]? {
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? pixels : nil
    }

    private static func image(gray pixels: [UInt8], width: Int, height: Int) -> CGImage? {
        var pixels = pixels
        return pixels.withUnsafeMutableBytes { buffer in
            CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            )?.makeImage()
        }
    }

    private static func image(rgba pixels: [UInt8], width: Int, height: Int) -> CGImage? {
        var pixels = pixels
        return pixels.withUnsafeMutableBytes { buffer in
            CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            )?.makeImage()
        }
    }
}

/// A small deterministic generator, so the mat looks the same every time.
private struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next(in range: ClosedRange<CGFloat>) -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let unit = CGFloat(state >> 11) / CGFloat(1 << 53)
        return range.lowerBound + unit * (range.upperBound - range.lowerBound)
    }
}
