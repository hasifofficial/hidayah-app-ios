//
//  WatchPrayerWidget.swift
//  hidayah-app-watch-widget
//

import SwiftUI
import WidgetKit

@main
struct HidayahWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        WatchPrayerWidget()
        WatchPrayerDayWidget()
    }
}

/// The next prayer on the watch face and in the Smart Stack.
struct WatchPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: WatchPrayerStore.widgetKind,
            provider: WatchPrayerProvider(),
            content: { WatchPrayerWidgetView(entry: $0) }
        )
        .configurationDisplayName(LocalizedStringResource("watch_widget_prayer_title"))
        .description(LocalizedStringResource("watch_widget_prayer_description"))
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }
}

/// All five of the day's prayers, with the next one marked.
struct WatchPrayerDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: WatchPrayerStore.dayWidgetKind,
            provider: WatchPrayerProvider(),
            content: { entry in
                WatchPrayerDayView(content: entry.content)
                    .containerBackground(for: .widget) {
                        if let next = entry.content.next {
                            PrayerSky(prayer: next.prayer)
                        } else {
                            Color.black
                        }
                    }
            }
        )
        .configurationDisplayName(LocalizedStringResource("watch_widget_prayer_day_title"))
        .description(LocalizedStringResource("watch_widget_prayer_day_description"))
        .supportedFamilies([.accessoryRectangular])
    }
}

struct WatchPrayerEntry: TimelineEntry {
    let content: WatchPrayerEntryContent

    var date: Date { content.date }
}

/// Reads the times the Watch app last received from the iPhone.
struct WatchPrayerProvider: TimelineProvider {
    var store: WatchPrayerStore = .shared()

    func placeholder(in context: Context) -> WatchPrayerEntry {
        Self.sampleEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchPrayerEntry) -> Void) {
        let now = Date()
        let saved = WatchPrayerTimeline.make(for: store.load(), now: now).entries.first
        // The gallery shows sample times until the iPhone sends real ones.
        if context.isPreview, saved?.next == nil {
            completion(Self.sampleEntry(date: now))
        } else {
            completion(saved.map(WatchPrayerEntry.init) ?? Self.sampleEntry(date: now))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchPrayerEntry>) -> Void) {
        let result = WatchPrayerTimeline.make(for: store.load(), now: Date())
        completion(
            Timeline(
                entries: result.entries.map(WatchPrayerEntry.init),
                policy: result.reloadDate.map { .after($0) } ?? .never
            )
        )
    }

    static func sampleEntry(date: Date) -> WatchPrayerEntry {
        WatchPrayerEntry(content: WatchPrayerTimeline.content(at: date, in: .sample(on: date)))
    }
}
