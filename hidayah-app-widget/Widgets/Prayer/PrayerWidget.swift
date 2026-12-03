//
//  PrayerWidget.swift
//  hidayah-app-widget
//

import SwiftUI
import WidgetKit

struct PrayerWidget: Widget {
    /// Also used by the app's `PrayerTimesManager` to reload it.
    let kind: String = "PrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: PrayerProvider(),
            content: { PrayerWidgetEntryView(entry: $0) }
        )
        .configurationDisplayName(
            LocalizedStringResource("widget_prayer_title")
        )
        .description(
            LocalizedStringResource("widget_prayer_description")
        )
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}
