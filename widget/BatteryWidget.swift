//
//  widget.swift
//  widget
//
//  Created by apple on 2024/2/18.
//

import WidgetKit
import SwiftUI

let fd = FileManager.default
let ud = UserDefaults.standard
let ncFolder = AirBatteryModel.sharedFolder.appendingPathComponent("NearcastData")

// The app reloads the widgets when something changes, so this is only a safety net. `.atEnd` ran them every minute for nothing.
var widgetReload: TimelineReloadPolicy { .after(Date().addingTimeInterval(15 * 60)) }

@available(macOS 14, *)
struct ViewSizeTimelineProviderNew: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), data: [], family: context.family, mainApp: true, deviceName: "")
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        .current(family: context.family, deviceName: configuration.deviceName)
    }
    
    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        Timeline(entries: [.current(family: context.family, deviceName: configuration.deviceName)], policy: widgetReload)
    }
}

struct ViewSizeTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), data: [], family: context.family, mainApp: true, deviceName: "")
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(.current(family: context.family))
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        completion(Timeline(entries: [.current(family: context.family)], policy: widgetReload))
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let data: [Device]
    let family: WidgetFamily
    let mainApp: Bool
    let deviceName: String
    
    static func current(family: WidgetFamily, deviceName: String = "") -> SimpleEntry {
        let mainApp = NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == "com.lihaoyun6.AirBattery" }
        var data = AirBatteryModel.readData()
        for ncFile in getFiles(withExtension: "json", in: ncFolder) {
            data += AirBatteryModel.ncGetAll(url: ncFile, fromWidget: true)
        }
        if family == .systemLarge { data = Array(data.prefix(11)) }
        return SimpleEntry(date: Date(), data: data, family: family, mainApp: mainApp, deviceName: deviceName)
    }
}

struct batteryWidgetEntryView : View {
    var entry: ViewSizeTimelineProvider.Entry
    
    var body: some View {
        VStack {
            switch entry.family {
            case .systemSmall:
                RingGrid(entry: entry, rows: 2, columns: 2, label: .inside)
            case .systemMedium:
                RingGrid(entry: entry, rows: 1, columns: 4, label: .below)
            case .systemLarge:
                LargeWidgetView(entry: entry)
            default:
                EmptyView()
            }
        }.widgetURL(URL(string: "airbattery://reloadwingets"))
    }
}

struct LargeWidgetView : View {
    var entry: ViewSizeTimelineProvider.Entry
    let lineWidth = 6.0
    
    var body: some View {
        if !entry.mainApp{
            NotRunningView()
        } else {
            if entry.data.count == 0 {
                VStack(alignment:.leading) {
                    ForEach(0..<8) { index in
                        VStack{
                            HStack() {
                                Image("blank")
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 20, height: 20, alignment: .center)
                                Text("                       ")
                                    .font(.system(size: 11))
                                    .frame(height: 31, alignment: .center)
                                    .padding(.horizontal, 7)
                                Spacer()
                                Text("     ")
                                    .font(.system(size: 11))
                                Image("blank")
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 20, height: 20, alignment: .center)
                            }
                            if index != 7 { Divider() }
                        }
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 15)
            } else {
                VStack(alignment:.leading) {
                    ForEach(entry.data.indices, id: \.self) { index in
                        if index < 8 {
                            let item = entry.data[index]
                            VStack{
                                HStack() {
                                    Image(getDeviceIcon(item))
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                    //.foregroundColor(.blackWhite)
                                        .frame(width: 20, height: 20, alignment: .center)
                                    Text("\(((Date().timeIntervalSince1970 - item.lastUpdate) / 60) > 10 ? "⚠︎ " : "")\(item.deviceName)")
                                        .font(.system(size: 11))
                                        .frame(height: 31, alignment: .center)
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
                                if index != 7 { Divider() }
                            }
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

struct NotRunningView: View {
    var compact = false
    
    var body: some View {
        Text(compact ? "AirBattery is not running\nLaunch the app to make\nthe widget work" : "AirBattery is not running\nLaunch the app to make the widget work")
            .multilineTextAlignment(.center)
            .font(.system(size: compact ? 11 : 12, weight: .medium))
            .foregroundColor(Color.gray)
    }
}

enum PercentLabel { case none, inside, below }

// The sizes and opacities of the rings are measured on Apple's own Batteries widget.
struct RingGrid: View {
    var entry: SimpleEntry
    let rows: Int
    let columns: Int
    let label: PercentLabel
    
    var body: some View {
        if !entry.mainApp {
            NotRunningView(compact: columns == 2)
        } else {
            VStack(spacing: 17.5) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: columns == 2 ? 17.5 : 23.25) {
                        ForEach(0..<columns, id: \.self) { column in
                            let index = row * columns + column
                            cell(index < entry.data.count ? entry.data[index] : nil)
                        }
                    }
                }
            }
            .offset(y: label == .below ? 3 : 0)
        }
    }
    
    func cell(_ item: Device?) -> some View {
        // A blank keeps the line height: an empty string would push the ring down.
        let percent = item.map { $0.hasBattery ? "\($0.batteryLevel)%" : " " } ?? " "
        return VStack(spacing: 17) {
            ZStack {
                BatteryRing(item: item, charging: item.map { $0.isCharging != 0 || $0.acPowered } ?? false, sweep: label == .inside ? 0.78 : 1)
                if label == .inside {
                    Text(percent)
                        .font(.system(size: 10, weight: .medium))
                        .offset(x: 1, y: 25)
                }
            }
            if label == .below {
                Text(percent)
                    .font(.system(size: 17))
                    .fixedSize()
                    .frame(width: 57.5)
            }
        }
    }
}

// One gauge; without an item it is an empty slot.
struct BatteryRing: View {
    let item: Device?
    let charging: Bool
    var diameter = 57.5
    var lineWidth = 6.0
    var sweep = 1.0 // share of the circle in use: below 1 the ring is open at the bottom
    
    var body: some View {
        let level = min(max(Double(item?.batteryLevel ?? 0) / 100, 0), 1) * sweep
        let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        ZStack {
            Group {
                Circle().trim(from: 0, to: sweep).stroke(style: style).opacity(0.13)
                Circle().trim(from: 0, to: level).stroke(color, style: style).accented()
                // Nearly full, the round tip covers the start of the ring: its shadow keeps 98% apart from 100%.
                if sweep == 1 && level > 0.95 && level < 1 {
                    Circle().trim(from: level - 0.001, to: level).stroke(color, style: style)
                        .shadow(color: .black, radius: lineWidth * 0.76)
                        .clipShape(Circle().stroke(lineWidth: lineWidth))
                    Circle().trim(from: 0.5, to: level).stroke(color, style: style).accented()
                }
            }
            .rotationEffect(.degrees(sweep == 1 ? 270 : 90 + (1 - sweep) * 180))
            
            if let item = item { icon(getDeviceIcon(item)) }
            
            if charging {
                Image("batt_bolt_mask")
                    .resizable()
                    .scaledToFit()
                    .frame(width: lineWidth * 1.6 + 2)
                    .blendMode(.destinationOut)
                    .offset(y: -(diameter + 1) / 2)
                Image("batt_bolt")
                    .resizable()
                    .scaledToFit()
                    .frame(width: lineWidth * 1.6)
                    .foregroundColor(item?.batteryLevel == 100 ? .green : .primary)
                    .offset(y: -(diameter + 1) / 2)
            }
        }
        .frame(width: diameter, height: diameter)
        .compositingGroup()
    }
    
    // System colors, as in Apple's widget; the thresholds stay those of the app.
    var color: Color {
        switch item.map(getPowerColor) {
        case "my_red": return .red
        case "my_yellow": return .yellow
        default: return .green
        }
    }
    
    // Apple draws SF Symbols; the images of the app stand in for those this system does not have.
    @ViewBuilder
    func icon(_ name: String) -> some View {
        if NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil {
            Image(systemName: name)
                .font(.system(size: diameter * 0.41))
                .symbolRenderingMode(.hierarchical)
        } else {
            Image(name)
                .resizable()
                .scaledToFit()
                .frame(width: diameter * 0.47, height: diameter * 0.42)
        }
    }
}

struct BatteryView: View {
    var item: Device
    var body: some View {
        let width = round(max(1, min(19, Double(item.batteryLevel)/100*19)))
        ZStack{
            ZStack(alignment: .leading) {
                Image("batt_outline_bold")
                Group{
                    Rectangle()
                        .fill(Color(getPowerColor(item)))
                        .frame(width: width, height: 8, alignment: .leading)
                        .clipShape(RoundedRectangle(cornerRadius: 1.5, style: .continuous))
                }.offset(x:2)
            }
            //.frame(width: 25.5, height: 12, alignment: .leading)
            if item.deviceID == "@MacInternalBattery" {
                if item.acPowered {
                    Image("batt_" + ((item.isCharging != 0 || item.isCharged) ? "bolt" : "plug") + "_mask")
                        .blendMode(.destinationOut)
                        .offset(x:-1.5)
                    Image("batt_" + ((item.isCharging != 0 || item.isCharged) ? "bolt" : "plug"))
                        .offset(x:-1.5)
                        .foregroundColor(.blackWhite)
                }
            }else{
                if item.isCharging != 0 {
                    Image("batt_" + ((item.isCharging == 5) ? "plug" : "bolt") + "_mask")
                        .blendMode(.destinationOut)
                        .offset(x:-1.5)
                    Image("batt_" + ((item.isCharging == 5) ? "plug" : "bolt"))
                        .offset(x:-1.5)
                        .foregroundColor(.blackWhite)
                }
            }
        }.compositingGroup()
    }
}

struct batteryWidget: Widget {
    let kind: String = "widget.battery"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ViewSizeTimelineProvider()) { entry in
            batteryWidgetEntryView(entry: entry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .widgetBackground()
        }
        .configurationDisplayName("Batteries")
        .description("Displays battery usage for your devices from AirBattery")
        .disableContentMarginsIfNeeded()
        .blurredBackground()
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
