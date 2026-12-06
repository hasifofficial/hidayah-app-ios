//
//  PrayerScene.swift
//  hidayah-app
//

import SwiftUI

// One mosque through the day, drawn in code from the same shapes as the
// prayer illustrations in `Assets.xcassets/Illustrations`. Each time of day is a set of values (where
// the sun and moon are, the sky's colours, how many stars) rather than a
// picture, so moving between two times can move the sun across the sky
// instead of swapping images.

// MARK: - Phase

extension Prayer {
    /// Where this time sits in the day's loop: Fajr is 0, Isha is 7.
    var scenePhase: Double {
        Double(Prayer.allCases.firstIndex(of: self) ?? 0)
    }

    /// The phase to move to from `current` to reach `prayer`, always going
    /// forward through the day, so Isha to Fajr carries on through the night
    /// instead of running the sun backwards.
    static func scenePhase(after current: Double, toward prayer: Prayer) -> Double {
        let count = Double(Prayer.allCases.count)
        let wrapped = current.truncatingRemainder(dividingBy: count)
        let position = wrapped < 0 ? wrapped + count : wrapped
        var step = (prayer.scenePhase - position).truncatingRemainder(dividingBy: count)
        if step < 0 { step += count }
        return current + step
    }
}

// MARK: - Colour

struct SceneRGB: Equatable {
    var r: Double
    var g: Double
    var b: Double

    init(_ hex: Int) {
        r = Double((hex >> 16) & 0xFF) / 255
        g = Double((hex >> 8) & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
    }

    private init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    func mixed(with other: SceneRGB, _ t: Double) -> SceneRGB {
        SceneRGB(r: lerp(r, other.r, t), g: lerp(g, other.g, t), b: lerp(b, other.b, t))
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b) }
}

private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
    a + (b - a) * t
}

private func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
    CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t))
}

private func lerp(_ a: [SceneRGB], _ b: [SceneRGB], _ t: Double) -> [SceneRGB] {
    zip(a, b).map { $0.mixed(with: $1, t) }
}

// MARK: - Style

/// Everything that changes through the day. Points are in the 120×120 space
/// the illustrations are drawn in.
struct PrayerSceneStyle {
    /// Four stops each, so any two skies can blend.
    var skyStops: [Double]
    var skyColors: [SceneRGB]
    /// The tile's thick lower edge.
    var edge: SceneRGB
    var hillBack: [SceneRGB]
    var hillFront: [SceneRGB]
    /// Dome, dome shade, wall, wall shade, windows.
    var mosque: [SceneRGB]

    var sunCenter: CGPoint
    var sunRadius: Double
    var sunOpacity: Double
    /// Centre, middle and edge of the sun's disc.
    var sunColors: [SceneRGB]
    var rayColor: SceneRGB
    var rayOpacity: Double

    var moonCenter: CGPoint
    var moonRadius: Double
    var moonOpacity: Double

    var stars: Double
    var clouds: Double
    /// Maghrib's streaks of lit cloud.
    var streaks: Double

    /// The card's sky behind the blurred scene; see `PrayerSky`.
    var card: [SceneRGB]

    func mixed(with o: PrayerSceneStyle, _ t: Double) -> PrayerSceneStyle {
        PrayerSceneStyle(
            skyStops: zip(skyStops, o.skyStops).map { lerp($0, $1, t) },
            skyColors: lerp(skyColors, o.skyColors, t),
            edge: edge.mixed(with: o.edge, t),
            hillBack: lerp(hillBack, o.hillBack, t),
            hillFront: lerp(hillFront, o.hillFront, t),
            mosque: lerp(mosque, o.mosque, t),
            sunCenter: lerp(sunCenter, o.sunCenter, t),
            sunRadius: lerp(sunRadius, o.sunRadius, t),
            sunOpacity: lerp(sunOpacity, o.sunOpacity, t),
            sunColors: lerp(sunColors, o.sunColors, t),
            rayColor: rayColor.mixed(with: o.rayColor, t),
            rayOpacity: lerp(rayOpacity, o.rayOpacity, t),
            moonCenter: lerp(moonCenter, o.moonCenter, t),
            moonRadius: lerp(moonRadius, o.moonRadius, t),
            moonOpacity: lerp(moonOpacity, o.moonOpacity, t),
            stars: lerp(stars, o.stars, t),
            clouds: lerp(clouds, o.clouds, t),
            streaks: lerp(streaks, o.streaks, t),
            card: lerp(card, o.card, t)
        )
    }

    /// The scene at any point in the day's loop, blending the two times
    /// either side of it.
    static func at(_ phase: Double) -> PrayerSceneStyle {
        let all = Prayer.allCases
        let count = Double(all.count)
        var position = phase.truncatingRemainder(dividingBy: count)
        if position < 0 { position += count }
        let index = Int(position.rounded(.down)) % all.count
        let t = position - position.rounded(.down)
        let from = style(for: all[index])
        guard t > 0 else { return from }
        return from.mixed(with: style(for: all[(index + 1) % all.count]), t)
    }

    // swiftlint:disable:next function_body_length
    static func style(for prayer: Prayer) -> PrayerSceneStyle {
        let c = { (hexes: [Int]) in hexes.map(SceneRGB.init) }
        let card = c(PrayerSky.hexes(for: prayer))

        switch prayer {
        case .fajr:
            // The first light under a thin moon; the sun still below the hills.
            return PrayerSceneStyle(
                skyStops: [0, 0.45, 0.72, 0.9],
                skyColors: c([0x1E2A6B, 0x5A5FB5, 0xE59AA8, 0xFFD9A0]),
                edge: SceneRGB(0x171F52),
                hillBack: c([0x6A6FB8, 0x3E4690]), hillFront: c([0x2C5C63, 0x173A44]),
                mosque: c([0x6E86C8, 0x2F4385, 0xB9C3E8, 0x8794CB, 0xFFE08A]),
                sunCenter: CGPoint(x: 18, y: 116), sunRadius: 20, sunOpacity: 0,
                sunColors: c([0xFFF6C8, 0xFFCB45, 0xFF9A2B]),
                rayColor: SceneRGB(0xFFC23A), rayOpacity: 0,
                moonCenter: CGPoint(x: 86, y: 38), moonRadius: 14, moonOpacity: 1,
                stars: 1, clouds: 0, streaks: 0, card: card
            )
        case .sunrise:
            return PrayerSceneStyle(
                skyStops: [0, 0.5, 0.85, 1],
                skyColors: c([0x7CC4F2, 0xFFE0A8, 0xFFB36B, 0xFFB36B]),
                edge: SceneRGB(0xC77B35),
                hillBack: c([0xA5E8C4, 0x5CC593]), hillFront: c([0x4CBF85, 0x1E7D50]),
                mosque: c([0xE8A24A, 0xA86216, 0xFFF6E4, 0xF0DDBB, 0xB4722A]),
                sunCenter: CGPoint(x: 28, y: 78), sunRadius: 22, sunOpacity: 1,
                sunColors: c([0xFFF6C8, 0xFFCB45, 0xFF9A2B]),
                rayColor: SceneRGB(0xFFC23A), rayOpacity: 1,
                moonCenter: CGPoint(x: 106, y: 94), moonRadius: 14, moonOpacity: 0,
                stars: 0, clouds: 0.85, streaks: 0, card: card
            )
        case .israk:
            return PrayerSceneStyle(
                skyStops: [0, 0.45, 0.85, 1],
                skyColors: c([0x8CCBEA, 0xFFE9BC, 0xFFC98A, 0xFFC98A]),
                edge: SceneRGB(0xC98B3F),
                hillBack: c([0xB5E3B0, 0x7CC58A]), hillFront: c([0x63BE7C, 0x2C8452]),
                mosque: c([0xE0A860, 0x9C6420, 0xFFF8EA, 0xEFDDBE, 0xB4722A]),
                sunCenter: CGPoint(x: 32, y: 56), sunRadius: 15, sunOpacity: 1,
                sunColors: c([0xFFF8D4, 0xFFD05A, 0xFFA02E]),
                rayColor: SceneRGB(0xFFBE3C), rayOpacity: 1,
                moonCenter: CGPoint(x: 106, y: 94), moonRadius: 14, moonOpacity: 0,
                stars: 0, clouds: 0.9, streaks: 0, card: card
            )
        case .dhuha:
            return PrayerSceneStyle(
                skyStops: [0, 0.6, 1, 1],
                skyColors: c([0x3FA9D8, 0x9ADBEA, 0xEAF8E6, 0xEAF8E6]),
                edge: SceneRGB(0x1F7C99),
                hillBack: c([0xA6E5B4, 0x62C48A]), hillFront: c([0x4FBE7E, 0x1F8250]),
                mosque: c([0x37B0A0, 0x146B62, 0xFFFFFF, 0xDDEBE8, 0x3B9DB8]),
                sunCenter: CGPoint(x: 40, y: 38), sunRadius: 14, sunOpacity: 1,
                sunColors: c([0xFFFBE0, 0xFFDB55, 0xFFB52A]),
                rayColor: SceneRGB(0xFFDC66), rayOpacity: 1,
                moonCenter: CGPoint(x: 106, y: 94), moonRadius: 14, moonOpacity: 0,
                stars: 0, clouds: 0.9, streaks: 0, card: card
            )
        case .dhuhr:
            return PrayerSceneStyle(
                skyStops: [0, 0.6, 1, 1],
                skyColors: c([0x1E96EE, 0x6CC6FA, 0xC9EEFF, 0xC9EEFF]),
                edge: SceneRGB(0x1465AE),
                hillBack: c([0x9AE3B4, 0x53BE85]), hillFront: c([0x43B878, 0x1A7748]),
                mosque: c([0x2FB47A, 0x0F6B45, 0xFFFFFF, 0xDCE8EE, 0x2D8FC4]),
                sunCenter: CGPoint(x: 60, y: 27), sunRadius: 12.5, sunOpacity: 1,
                sunColors: c([0xFFFBE0, 0xFFD84A, 0xFFB020]),
                rayColor: SceneRGB(0xFFE27A), rayOpacity: 1,
                moonCenter: CGPoint(x: 106, y: 94), moonRadius: 14, moonOpacity: 0,
                stars: 0, clouds: 0.9, streaks: 0, card: card
            )
        case .asr:
            return PrayerSceneStyle(
                skyStops: [0, 0.5, 0.85, 1],
                skyColors: c([0x4FA8DE, 0xBFD9C8, 0xFFD98A, 0xFFD98A]),
                edge: SceneRGB(0xB8852F),
                hillBack: c([0xD8CF7A, 0xA3A648]), hillFront: c([0x8DAE4C, 0x557A2A]),
                mosque: c([0xD9A441, 0x94661A, 0xFFF4DA, 0xE9D3A2, 0xA8742C]),
                sunCenter: CGPoint(x: 84, y: 44), sunRadius: 16, sunOpacity: 1,
                sunColors: c([0xFFF6C8, 0xFFCF4D, 0xF79A1E]),
                rayColor: SceneRGB(0xFFC94A), rayOpacity: 1,
                moonCenter: CGPoint(x: 14, y: 108), moonRadius: 14, moonOpacity: 0,
                stars: 0, clouds: 0.9, streaks: 0, card: card
            )
        case .maghrib:
            // The sun going down on the right, with the moon about to rise
            // on the left.
            return PrayerSceneStyle(
                skyStops: [0, 0.4, 0.68, 0.92],
                skyColors: c([0x5B2E83, 0xC2437F, 0xFF7A4F, 0xFFC15E]),
                edge: SceneRGB(0x4A2163),
                hillBack: c([0xA2487F, 0x6B2C66]), hillFront: c([0x4F2560, 0x2E1442]),
                mosque: c([0x7A2F6E, 0x431742, 0x5E2A63, 0x48204F, 0xFFC15E]),
                sunCenter: CGPoint(x: 90, y: 80), sunRadius: 24, sunOpacity: 1,
                sunColors: c([0xFFE9A0, 0xFF9A4A, 0xF2553C]),
                rayColor: SceneRGB(0xFF9A4A), rayOpacity: 0,
                moonCenter: CGPoint(x: 14, y: 108), moonRadius: 14, moonOpacity: 0,
                stars: 0.35, clouds: 0, streaks: 1, card: card
            )
        case .isha:
            // Night, with the moon up and the lamps lit.
            return PrayerSceneStyle(
                skyStops: [0, 0.6, 1, 1],
                skyColors: c([0x0B1238, 0x1F2F6B, 0x34509A, 0x34509A]),
                edge: SceneRGB(0x060A24),
                hillBack: c([0x24407A, 0x172A58]), hillFront: c([0x12504A, 0x082B2E]),
                mosque: c([0x2E7D74, 0x123F42, 0x3A4F8C, 0x2A3A70, 0xFFD36B]),
                sunCenter: CGPoint(x: 104, y: 118), sunRadius: 20, sunOpacity: 0,
                sunColors: c([0xFFE9A0, 0xFF9A4A, 0xF2553C]),
                rayColor: SceneRGB(0xFF9A4A), rayOpacity: 0,
                moonCenter: CGPoint(x: 42, y: 36), moonRadius: 18, moonOpacity: 1,
                stars: 1, clouds: 0, streaks: 0, card: card
            )
        }
    }
}

// MARK: - Drawing

/// The scene at one point in the day, filling the largest square that fits.
struct PrayerSceneArt: View {
    let phase: Double

    init(phase: Double) {
        self.phase = phase
    }

    init(prayer: Prayer) {
        phase = prayer.scenePhase
    }

    var body: some View {
        Canvas { context, size in
            PrayerScenePainter.draw(in: &context, size: size, phase: phase)
        }
        .accessibilityHidden(true)
    }
}

private enum PrayerScenePainter {
    private static let tile = Path(
        roundedRect: CGRect(x: 12, y: 10, width: 96, height: 92),
        cornerRadius: 25,
        style: .circular
    )

    static func draw(in context: inout GraphicsContext, size: CGSize, phase: Double) {
        let style = PrayerSceneStyle.at(phase)
        let scale = min(size.width, size.height) / 120
        context.translateBy(x: (size.width - 120 * scale) / 2, y: (size.height - 120 * scale) / 2)
        context.scaleBy(x: scale, y: scale)

        drawShadow(in: context)

        context.fill(
            Path(roundedRect: CGRect(x: 12, y: 15, width: 96, height: 92), cornerRadius: 25, style: .circular),
            with: .color(style.edge.color)
        )
        let stops = zip(style.skyStops, style.skyColors).map {
            Gradient.Stop(color: $1.color, location: $0)
        }
        context.fill(
            tile,
            with: .linearGradient(Gradient(stops: stops), startPoint: CGPoint(x: 0, y: 10), endPoint: CGPoint(x: 0, y: 102))
        )

        var sky = context
        sky.clip(to: tile)
        drawStars(in: sky, style: style)
        drawMoon(in: sky, style: style)
        drawSun(in: sky, style: style, phase: phase)
        drawStreaks(in: sky, style: style)
        drawClouds(in: sky, style: style, phase: phase)

        let back = hill(start: 88, control1: CGPoint(x: 34, y: 74), mid: CGPoint(x: 62, y: 84),
                        control2: CGPoint(x: 90, y: 92), end: 80)
        sky.fill(back, with: gradient(style.hillBack, top: 74, bottom: 110))
        drawMosque(in: sky, colours: style.mosque)
        let front = hill(start: 96, control1: CGPoint(x: 36, y: 86), mid: CGPoint(x: 64, y: 92),
                         control2: CGPoint(x: 90, y: 97), end: 89)
        sky.fill(front, with: gradient(style.hillFront, top: 86, bottom: 110))

        // The tile's glossy highlight.
        var gloss = Path()
        gloss.move(to: CGPoint(x: 19, y: 36))
        gloss.addQuadCurve(to: CGPoint(x: 38, y: 17), control: CGPoint(x: 19, y: 17))
        gloss.addLine(to: CGPoint(x: 70, y: 17))
        context.stroke(gloss, with: .color(.white.opacity(0.38)),
                       style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
    }

    // MARK: Parts

    private static func drawShadow(in context: GraphicsContext) {
        var shadow = context
        shadow.translateBy(x: 60, y: 111)
        shadow.scaleBy(x: 1, y: 5.0 / 42)
        shadow.fill(
            Path(ellipseIn: CGRect(x: -42, y: -42, width: 84, height: 84)),
            with: .radialGradient(
                Gradient(colors: [.black.opacity(0.28), .black.opacity(0)]),
                center: .zero, startRadius: 0, endRadius: 42
            )
        )
    }

    private static func drawSun(in context: GraphicsContext, style: PrayerSceneStyle, phase: Double) {
        guard style.sunOpacity > 0.01 else { return }
        var sun = context
        sun.opacity = style.sunOpacity
        let c = style.sunCenter
        let r = style.sunRadius

        sun.fill(circle(c, r * 1.75), with: .color(SceneRGB(0xFFF3C4).color.opacity(0.4)))

        if style.rayOpacity > 0.01 {
            var rays = sun
            rays.opacity = style.sunOpacity * style.rayOpacity
            // The rays turn slowly as the sun travels.
            let turn = phase * 25
            for k in 0..<12 {
                let angle = Angle.degrees(turn + Double(k) * 30).radians
                var ray = Path()
                ray.move(to: CGPoint(x: c.x + cos(angle) * r * 1.3, y: c.y + sin(angle) * r * 1.3))
                ray.addLine(to: CGPoint(x: c.x + cos(angle) * r * 1.72, y: c.y + sin(angle) * r * 1.72))
                rays.stroke(ray, with: .color(style.rayColor.color),
                            style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            }
        }

        sun.fill(
            circle(c, r),
            with: .radialGradient(
                Gradient(colors: style.sunColors.map(\.color)),
                center: CGPoint(x: c.x - 0.2 * r, y: c.y - 0.3 * r),
                startRadius: 0, endRadius: 1.3 * r
            )
        )
    }

    private static func drawMoon(in context: GraphicsContext, style: PrayerSceneStyle) {
        guard style.moonOpacity > 0.01 else { return }
        var moon = context
        moon.opacity = style.moonOpacity
        let c = style.moonCenter
        let r = style.moonRadius

        moon.fill(circle(c, r * 1.42), with: .color(SceneRGB(0xFFE9A8).color.opacity(0.12)))
        moon.drawLayer { layer in
            layer.fill(
                circle(c, r),
                with: .linearGradient(
                    Gradient(colors: [SceneRGB(0xFFF6D0).color, SceneRGB(0xF2B437).color]),
                    startPoint: CGPoint(x: c.x - r, y: c.y - r),
                    endPoint: CGPoint(x: c.x + r, y: c.y + r)
                )
            )
            // Cut the crescent with a second disc up and to the right.
            layer.blendMode = .destinationOut
            layer.fill(circle(CGPoint(x: c.x + 0.42 * r, y: c.y - 0.36 * r), 0.87 * r), with: .color(.black))
        }
    }

    private static let starPoints: [(x: Double, y: Double, r: Double, hex: Int)] = [
        (22, 26, 4.5, 0xFFF3C4), (96, 22, 5, 0xFFF8DC), (24, 54, 3, 0xFFFFFF),
        (100, 60, 2.8, 0xFFFFFF), (64, 16, 2.6, 0xFFFFFF), (72, 58, 2.2, 0xFFFFFF),
    ]

    private static func drawStars(in context: GraphicsContext, style: PrayerSceneStyle) {
        guard style.stars > 0.01 else { return }
        var stars = context
        stars.opacity = style.stars
        for star in starPoints {
            stars.fill(sparkle(x: star.x, y: star.y, r: star.r), with: .color(SceneRGB(star.hex).color))
        }
    }

    private static func drawStreaks(in context: GraphicsContext, style: PrayerSceneStyle) {
        guard style.streaks > 0.01 else { return }
        var streaks = context
        streaks.opacity = style.streaks * 0.6
        var lines = Path()
        for (x1, x2, y) in [(20.0, 50.0, 44.0), (66, 96, 36), (74, 100, 50)] {
            lines.move(to: CGPoint(x: x1, y: y))
            lines.addLine(to: CGPoint(x: x2, y: y))
        }
        streaks.stroke(lines, with: .color(SceneRGB(0xFFD2A8).color),
                       style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
    }

    private static func drawClouds(in context: GraphicsContext, style: PrayerSceneStyle, phase: Double) {
        guard style.clouds > 0.01 else { return }
        var clouds = context
        clouds.opacity = style.clouds
        // They drift right as the day goes on.
        let count = Double(Prayer.allCases.count)
        var day = phase.truncatingRemainder(dividingBy: count)
        if day < 0 { day += count }
        clouds.drawLayer { layer in
            layer.fill(cloud(x: 2 + day * 7, y: 26, scale: 0.85), with: .color(.white))
            layer.fill(cloud(x: 62 + day * 6, y: 46, scale: 0.6), with: .color(.white))
        }
    }

    private static func drawMosque(in context: GraphicsContext, colours: [SceneRGB]) {
        let dome = colours[0].color
        let domeDark = colours[1].color
        let wall = colours[2].color
        let wallDark = colours[3].color
        let window = colours[4].color

        for x in [30.0, 84] {
            context.fill(Path(roundedRect: CGRect(x: x, y: 56, width: 7, height: 38), cornerRadius: 1.5),
                         with: .color(wallDark))
            context.fill(Path(roundedRect: CGRect(x: x - 1.5, y: 64, width: 10, height: 3), cornerRadius: 1.5),
                         with: .color(wall))
            var cap = Path()
            cap.move(to: CGPoint(x: x, y: 56))
            cap.addQuadCurve(to: CGPoint(x: x + 3.5, y: 45), control: CGPoint(x: x, y: 49))
            cap.addQuadCurve(to: CGPoint(x: x + 7, y: 56), control: CGPoint(x: x + 7, y: 49))
            cap.closeSubpath()
            context.fill(cap, with: .color(dome))
        }

        context.fill(Path(roundedRect: CGRect(x: 40, y: 74, width: 41, height: 20), cornerRadius: 2),
                     with: .color(wall))

        var domePath = Path()
        domePath.move(to: CGPoint(x: 44, y: 74))
        domePath.addCurve(to: CGPoint(x: 60.5, y: 46), control1: CGPoint(x: 40, y: 60), control2: CGPoint(x: 52, y: 56))
        domePath.addCurve(to: CGPoint(x: 77, y: 74), control1: CGPoint(x: 69, y: 56), control2: CGPoint(x: 81, y: 60))
        domePath.closeSubpath()
        context.fill(domePath, with: .color(dome))

        var shade = Path()
        shade.move(to: CGPoint(x: 66, y: 53))
        shade.addCurve(to: CGPoint(x: 77, y: 74), control1: CGPoint(x: 74, y: 59), control2: CGPoint(x: 80, y: 63))
        shade.addLine(to: CGPoint(x: 69, y: 74))
        shade.addCurve(to: CGPoint(x: 66, y: 53), control1: CGPoint(x: 73, y: 66), control2: CGPoint(x: 71, y: 59))
        shade.closeSubpath()
        context.fill(shade, with: .color(domeDark.opacity(0.45)))

        var shine = Path()
        shine.move(to: CGPoint(x: 50, y: 70))
        shine.addQuadCurve(to: CGPoint(x: 57, y: 55), control: CGPoint(x: 48, y: 62))
        context.stroke(shine, with: .color(.white.opacity(0.45)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))

        var finial = Path()
        finial.move(to: CGPoint(x: 60.5, y: 47))
        finial.addLine(to: CGPoint(x: 60.5, y: 41))
        context.stroke(finial, with: .color(SceneRGB(0xE9BF4C).color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        context.fill(circle(CGPoint(x: 60.5, y: 40), 2.2), with: .color(SceneRGB(0xF6D77A).color))

        var door = Path()
        door.move(to: CGPoint(x: 55.5, y: 94))
        door.addLine(to: CGPoint(x: 55.5, y: 85))
        door.addQuadCurve(to: CGPoint(x: 60.5, y: 78), control: CGPoint(x: 55.5, y: 80))
        door.addQuadCurve(to: CGPoint(x: 65.5, y: 85), control: CGPoint(x: 65.5, y: 80))
        door.addLine(to: CGPoint(x: 65.5, y: 94))
        door.closeSubpath()
        context.fill(door, with: .color(window))

        for x in [45.0, 71] {
            var arch = Path()
            arch.move(to: CGPoint(x: x, y: 89))
            arch.addLine(to: CGPoint(x: x, y: 83.5))
            arch.addQuadCurve(to: CGPoint(x: x + 2.5, y: 79.5), control: CGPoint(x: x, y: 80.5))
            arch.addQuadCurve(to: CGPoint(x: x + 5, y: 83.5), control: CGPoint(x: x + 5, y: 80.5))
            arch.addLine(to: CGPoint(x: x + 5, y: 89))
            arch.closeSubpath()
            context.fill(arch, with: .color(window))
        }
    }

    // MARK: Shapes

    private static func circle(_ center: CGPoint, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private static func sparkle(x: Double, y: Double, r: Double) -> Path {
        var p = Path()
        let c = CGPoint(x: x, y: y)
        p.move(to: CGPoint(x: x, y: y - r))
        p.addQuadCurve(to: CGPoint(x: x + r, y: y), control: c)
        p.addQuadCurve(to: CGPoint(x: x, y: y + r), control: c)
        p.addQuadCurve(to: CGPoint(x: x - r, y: y), control: c)
        p.addQuadCurve(to: CGPoint(x: x, y: y - r), control: c)
        p.closeSubpath()
        return p
    }

    private static func cloud(x: Double, y: Double, scale k: Double) -> Path {
        var p = Path()
        for (cx, cy, r) in [(6.0, 8.0, 6.0), (14, 5, 8), (23, 8, 6)] {
            p.addEllipse(in: CGRect(x: x + (cx - r) * k, y: y + (cy - r) * k, width: 2 * r * k, height: 2 * r * k))
        }
        p.addRoundedRect(in: CGRect(x: x + 2 * k, y: y + 7 * k, width: 25 * k, height: 7 * k),
                         cornerSize: CGSize(width: 3.5 * k, height: 3.5 * k))
        return p
    }

    private static func hill(start: Double, control1: CGPoint, mid: CGPoint, control2: CGPoint, end: Double) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 8, y: start))
        p.addQuadCurve(to: mid, control: control1)
        p.addQuadCurve(to: CGPoint(x: 112, y: end), control: control2)
        p.addLine(to: CGPoint(x: 112, y: 110))
        p.addLine(to: CGPoint(x: 8, y: 110))
        p.closeSubpath()
        return p
    }

    private static func gradient(_ colours: [SceneRGB], top: Double, bottom: Double) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: colours.map(\.color)),
                        startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: bottom))
    }
}
