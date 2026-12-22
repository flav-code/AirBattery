//
//  BatteryWidget3.swift
//  AirBattery
//
//  Created by apple on 2024/6/8.
//

import WidgetKit
import SwiftUI

struct batteryWidgetEntryView3 : View {
    var entry: ViewSizeTimelineProvider.Entry
    
    var body: some View {
        VStack {
            switch entry.family {
            case .systemSmall:
                RingGrid(entry: entry, rows: 2, columns: 2, label: .none)
            case .systemMedium:
                RingGrid(entry: entry, rows: 2, columns: 4, label: .none)
            default:
                EmptyView()
            }
        }.widgetURL(URL(string: "airbattery://reloadwingets"))
    }
}

struct batteryWidget3: Widget {
    let kind: String = "widget.battery.part4"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ViewSizeTimelineProvider()) { entry in
            batteryWidgetEntryView3(entry: entry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .widgetBackground()
        }
        .configurationDisplayName("Batteries")
        .description("Displays battery usage for your devices without percentage")
        .disableContentMarginsIfNeeded()
        .blurredBackground()
        .supportedFamilies([.systemMedium, .systemSmall])
    }
}
