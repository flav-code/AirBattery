//
//  DoubleBatteryWidget.swift
//  AirBatteryWidgetExtension
//
//  Created by apple on 2024/2/20.
//

import WidgetKit
import SwiftUI

struct LargeWidgetView2: View {
    var entry: ViewSizeTimelineProvider.Entry
    let lineWidth = 6.0
    
    var body: some View {
        if !entry.mainApp{
            NotRunningView()
        } else {
            if entry.data.count == 0 {
                VStack(alignment:.leading) {
                    ForEach(0..<11) { index in
                        VStack{
                            HStack() {
                                Image("blank")
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 20, height: 20, alignment: .center)
                                Text("                       ")
                                    .font(.system(size: 11))
                                    .frame(height: 20, alignment: .center)
                                    .padding(.horizontal, 7)
                                Spacer()
                                Text("     ")
                                    .font(.system(size: 11))
                                Image("blank")
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 20, height: 20, alignment: .center)
                            }
                            if index != 10 { Divider().padding(.top, -2) }
                        }
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 15)
            } else {
                VStack(alignment:.leading) {
                    ForEach(entry.data.indices, id: \.self) { index in
                        let item = entry.data[index]
                        VStack{
                            HStack() {
                                Image(getDeviceIcon(item))
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 20, height: 20, alignment: .center)
                                Text("\(((Date().timeIntervalSince1970 - item.lastUpdate) / 60) > 10 ? "⚠︎ " : "")\(item.deviceName)")
                                    .font(.system(size: 11))
                                    .frame(height: 20, alignment: .center)
                                    .padding(.horizontal, 7)
                                Spacer()
                                if item.batteryLevel <= 10 {
                                    Text("\(item.batteryLevel)%") .font(.system(size: 11))
                                        .foregroundColor(.darkMyRed)
                                } else {
                                    Text("\(item.batteryLevel)%") .font(.system(size: 11))
                                }
                                
                                /*Image(getBatteryIcon(item))
                                 .resizable()
                                 .aspectRatio(contentMode: .fit)
                                 .frame(width: 20, height: 20, alignment: .center)
                                 */
                                BatteryView(item: item)
                                    .scaleEffect(0.76)
                            }
                            if index != 10 { Divider().padding(.top, -2) }
                        }
                    }
                    Spacer()
                }
                .offset(y:4)
                .padding(.vertical, 8)
                .padding(.horizontal, 18)
            }
        }
    }
}

struct singleBatteryWidgetEntryView: View {
    var entry: ViewSizeTimelineProvider.Entry
    var item: Device?
    var deviceName: String
    var warringText: String
    
    var body: some View {
        if !entry.mainApp {
            NotRunningView(compact: true)
        } else {
            VStack(spacing: 10) {
                ZStack {
                    BatteryRing(item: item, charging: item.map { $0.isCharging != 0 || $0.acPowered } ?? false, diameter: 110, lineWidth: 10, sweep: 0.8)
                    if let item = item, item.hasBattery {
                        Text("\(item.batteryLevel)%")
                            .font(.system(size: 17))
                            .offset(x: 1, y: 47)
                    }
                }
                if let item = item {
                    Text(item.deviceName)
                        .font(.system(size: 12))
                        .frame(width: 144, alignment: .center)
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else {
                    Text(deviceName == "" ? warringText : "Searching: ".local + deviceName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary.opacity(0.6))
                        .frame(width: 150, alignment: .center)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }.offset(y: (item?.isCharging ?? 0) != 0 ? 5 : 3.5)
        }
    }
}

struct batteryWidgetEntryView2: View {
    var entry: ViewSizeTimelineProvider.Entry
    
    var body: some View {
        VStack {
            switch entry.family {
            case .systemSmall:
                if #available(macOS 14, *) {
                    let item = entry.deviceName != "" ? entry.data.first(where: { $0.deviceName == entry.deviceName }) : nil
                    singleBatteryWidgetEntryView(entry: entry, item: item, deviceName: entry.deviceName, warringText: "Right click to configure".local)
                } else {
                    let deviceName = AirBatteryModel.singleDeviceName()
                    let item = deviceName != "" ? entry.data.first(where: { $0.deviceName == deviceName }) : nil
                    singleBatteryWidgetEntryView(entry: entry, item: item, deviceName: deviceName, warringText: "Select a Device in Preferences".local)
                }
            case .systemMedium:
                RingGrid(entry: entry, rows: 2, columns: 4, label: .inside)
            case .systemLarge:
                LargeWidgetView2(entry: entry)
            default:
                EmptyView()
            }
        }.widgetURL(URL(string: "airbattery://reloadwingets"))
    }
}

@available(macOS 14, *)
struct batteryWidget2New: Widget {
    let kind: String = "widget.battery.part3"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: ViewSizeTimelineProviderNew()) { entry in
            batteryWidgetEntryView2(entry: entry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .widgetBackground()
        }
        .configurationDisplayName("Batteries")
        .description("Displays the battery usage of a specific device")
        .disableContentMarginsIfNeeded()
        .blurredBackground()
        .supportedFamilies([.systemSmall])
    }
}

struct batteryWidget2: Widget {
    let kind: String = "widget.battery.part2"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ViewSizeTimelineProvider()) { entry in
            batteryWidgetEntryView2(entry: entry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .widgetBackground()
        }
        .configurationDisplayName("Batteries")
        .description("More ways to displays battery usage for your devices")
        .disableContentMarginsIfNeeded()
        .blurredBackground()
        .supportFamily()
    }
}
