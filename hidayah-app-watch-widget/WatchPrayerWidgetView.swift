//
//  WatchPrayerWidgetView.swift
//  hidayah-app-watch-widget
//

import SwiftUI
import UIKit
import WidgetKit

struct WatchPrayerWidgetView: View {
    let entry: WatchPrayerEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) {
                // Shown in the Smart Stack; watch faces leave it out.
                if let next = entry.content.next {
                    PrayerSky(prayer: next.prayer)
                } else {
                    Color.black
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            WatchPrayerCircularView(content: entry.content)
        case .accessoryInline:
            WatchPrayerInlineView(content: entry.content)
        case .accessoryCorner:
            WatchPrayerCornerView(content: entry.content)
        default:
            WatchPrayerRectangularView(content: entry.content)
        }
    }
}

extension WatchPrayerEntryContent {
    /// A word or two for a complication without the next prayer.
    var shortMessage: String {
        switch kind {
        case .off: return String(localized: "watch_widget_prayer_off")
        case .stale: return String(localized: "watch_widget_prayer_stale")
        case .notSynced, .noPlace, .upcoming: return String(localized: "watch_widget_prayer_setup")
        }
    }

    /// Spelled out, for the rectangular complication.
    var longMessage: String {
        switch kind {
        case .off: return String(localized: "watch_widget_prayer_off_message")
        case .stale: return String(localized: "watch_prayer_stale_message")
        case .notSynced, .noPlace, .upcoming: return String(localized: "watch_prayer_setup_message")
        }
    }

    var emptySymbol: String {
        kind == .off ? "moon.zzz" : "iphone"
    }

    /// "Asr 4:29 PM".
    func nameAndTime(_ next: PrayerMoment, compact: Bool = false) -> String {
        guard let schedule else { return next.prayer.displayName }
        let time = compact ? schedule.compactTimeText(next.date) : schedule.timeText(next.date)
        return "\(next.prayer.displayName) \(time)"
    }
}

/// A prayer's scene at `side` points. WidgetKit refuses an image much
/// bigger than the space it fills, and the scenes are 360 pixels, so each is
/// drawn down to size first.
///
/// Tinted faces would otherwise turn the scene into a solid white shape,
/// so there it's drawn in greys; tinted faces don't allow full colour.
/// Before watchOS 11, which can't do either, it's left out on them.
private struct PrayerIllustration: View {
    let prayer: Prayer
    let side: CGFloat

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        if let image = Self.image(named: prayer.illustration, side: side) {
            if #available(watchOS 11.0, *) {
                Image(uiImage: image)
                    .resizable()
                    .widgetAccentedRenderingMode(.desaturated)
                    .modifier(Framed(side: side))
            } else if renderingMode == .fullColor {
                Image(uiImage: image)
                    .resizable()
                    .modifier(Framed(side: side))
            }
        }
    }

    private struct Framed: ViewModifier {
        let side: CGFloat

        func body(content: Content) -> some View {
            content
                .scaledToFit()
                .frame(width: side, height: side)
                .accessibilityHidden(true)
        }
    }

    static func image(named name: String, side: CGFloat, scale: CGFloat = 2) -> UIImage? {
        guard let source = UIImage(named: name) else { return nil }
        let size = CGSize(width: side, height: side)
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        defer { UIGraphicsEndImageContext() }
        source.draw(in: CGRect(origin: .zero, size: size))
        return UIGraphicsGetImageFromCurrentImageContext()
    }
}

/// A ring filling from the last prayer to the next, around its name and
/// time. The ring moves on its own.
struct WatchPrayerCircularView: View {
    let content: WatchPrayerEntryContent

    var body: some View {
        if let next = content.next, let interval = content.interval, let schedule = content.schedule {
            ZStack {
                ProgressView(timerInterval: interval, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.circular)
                .widgetAccentable()

                VStack(spacing: -1) {
                    Text(next.prayer.displayName)
                        .font(.system(size: 11, weight: .semibold))
                    Text(schedule.compactTimeText(next.date))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(7)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(content.nameAndTime(next))
        } else {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: content.emptySymbol)
                    .font(.system(size: 20, weight: .medium))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(content.longMessage)
        }
    }
}

/// The next prayer's scene, name, time and a ticking countdown.
struct WatchPrayerRectangularView: View {
    let content: WatchPrayerEntryContent

    var body: some View {
        if let next = content.next, let schedule = content.schedule {
            HStack(spacing: 8) {
                PrayerIllustration(prayer: next.prayer, side: 42)

                VStack(alignment: .leading, spacing: 0) {
                    Text(next.prayer.displayName)
                        .font(.headline)
                        .widgetAccentable()
                    Text(schedule.timeText(next.date))
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .monospacedDigit()
                    // Not `.secondary`, which fades into the Smart Stack's sky.
                    Text(next.date, style: .timer)
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .opacity(0.85)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "watch_widget_prayer_title"))
                    .font(.headline)
                    .widgetAccentable()
                Text(content.longMessage)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}

/// "Asr 4:29 PM" above the clock.
struct WatchPrayerInlineView: View {
    let content: WatchPrayerEntryContent

    var body: some View {
        if let next = content.next {
            ViewThatFits {
                Text(content.nameAndTime(next))
                Text(content.nameAndTime(next, compact: true))
            }
        } else {
            Text(content.shortMessage)
        }
    }
}

/// The scene in the corner, the next prayer along the edge.
struct WatchPrayerCornerView: View {
    let content: WatchPrayerEntryContent

    var body: some View {
        if let next = content.next {
            PrayerIllustration(prayer: next.prayer, side: 28)
                .widgetLabel {
                    Text(content.nameAndTime(next, compact: true))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(content.nameAndTime(next))
        } else {
            Image(systemName: content.emptySymbol)
                .font(.system(size: 20, weight: .medium))
                .widgetLabel {
                    Text(content.shortMessage)
                }
                .accessibilityLabel(content.longMessage)
        }
    }
}

/// The next prayer and its countdown, over the day's five times with the
/// next one marked.
struct WatchPrayerDayView: View {
    let content: WatchPrayerEntryContent

    var body: some View {
        let times = content.dayTimes
        if let next = times.first(where: \.isNext), let schedule = content.schedule {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(next.prayer.displayName)
                        .font(.system(size: 13, weight: .bold))
                        .widgetAccentable()
                    Text(next.date, style: .timer)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .opacity(0.85)
                }
                .lineLimit(1)

                HStack(spacing: 2) {
                    ForEach(times, id: \.prayer) { time in
                        VStack(spacing: 0) {
                            Text(time.prayer.displayName)
                                .font(.system(size: 10, weight: .medium))
                            Text(schedule.compactTimeText(time.date))
                                .font(.system(size: 13, weight: time.isNext ? .bold : .semibold, design: .rounded))
                                .monospacedDigit()
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 2)
                        .background {
                            if time.isNext {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(.white.opacity(0.22))
                            }
                        }
                        .opacity(time.isNext ? 1 : 0.75)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(times.map { content.nameAndTime(PrayerMoment(prayer: $0.prayer, date: $0.date)) }.joined(separator: ", "))
        } else {
            WatchPrayerRectangularView(content: content)
        }
    }
}

#Preview("Day", as: .accessoryRectangular) {
    WatchPrayerDayWidget()
} timeline: {
    WatchPrayerProvider.sampleEntry(date: .now)
}

#Preview("Circular", as: .accessoryCircular) {
    WatchPrayerWidget()
} timeline: {
    WatchPrayerProvider.sampleEntry(date: .now)
}

#Preview("Rectangular", as: .accessoryRectangular) {
    WatchPrayerWidget()
} timeline: {
    WatchPrayerProvider.sampleEntry(date: .now)
    WatchPrayerEntry(content: WatchPrayerEntryContent(date: .now, kind: .off, schedule: nil))
}

#Preview("Inline", as: .accessoryInline) {
    WatchPrayerWidget()
} timeline: {
    WatchPrayerProvider.sampleEntry(date: .now)
}

#Preview("Corner", as: .accessoryCorner) {
    WatchPrayerWidget()
} timeline: {
    WatchPrayerProvider.sampleEntry(date: .now)
}
