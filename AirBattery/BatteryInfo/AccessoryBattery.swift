//
//  AccessoryBattery.swift
//  AirBattery
//

import Foundation
import IOKit.ps
import WidgetKit
import notify

// Private function of IOKit, the one `pmset -g accps` uses. Type 4: the accessories connected to this Mac.
@_silgen_name("IOPSCopyPowerSourcesByType")
private func IOPSCopyPowerSourcesByType(_ type: Int32) -> Unmanaged<CFTypeRef>?

/// Apple and Beats headphones connected to this Mac, read from the list Apple's own Batteries widget reads.
/// macOS signals every change to that list, so nothing has to be polled. Main thread only.
class AccessoryBattery {
    static let shared = AccessoryBattery()

    /// Names of the connected headphones.
    private(set) var connected = Set<String>()
    private var updateScheduled = false

    func startListening() {
        for name in ["accpowersources.attach", "accpowersources.source", "accpowersources.timeremaining", // an accessory
                     "powersources.source", "powersources.percent"] { // the Mac's own battery
            var token: Int32 = 0
            notify_register_dispatch("com.apple.system." + name, &token, .main) { _ in self.scheduleUpdate() }
        }
        refresh()
    }

    // macOS sends several signals for one change: they share one update.
    private func scheduleUpdate() {
        if updateScheduled { return }
        updateScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.updateScheduled = false
            InternalBattery.status = getPowerState()
            self.refresh()
            AirBatteryModel.updateWidgets()
        }
    }

    func refresh() {
        guard MagicBattery.shared.readBTDevice, let info = IOPSCopyPowerSourcesByType(4)?.takeRetainedValue() else { return }
        let sources = (IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef])
            .compactMap { IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any] }
            .filter { $0["Vendor ID"] as? Int == 0x004C && ["Headset", "Headphone"].contains($0["Accessory Category"] as? String) }
        let headphones = Dictionary(grouping: sources) { $0[kIOPSNameKey] as? String ?? "" }.filter { $0.key != "" }

        for name in connected.subtracting(headphones.keys) {
            for part in ["", " (Case)".local, " 🄻", " 🅁", " 🄻🅁"] { AirBatteryModel.hideDevice(name + part) }
        }
        connected = Set(headphones.keys)

        for (name, parts) in headphones {
            func battery(_ part: String) -> (level: UInt8, charging: Int)? {
                guard let source = parts.first(where: { $0["Part Identifier"] as? String == part }),
                      let level = source[kIOPSCurrentCapacityKey] as? Int else { return nil }
                return (UInt8(min(100, max(0, level))), source[kIOPSIsChargingKey] as? Bool == true ? 1 : 0)
            }
            let id = parts[0]["Group Identifier"] as? String ?? name
            let model = getHeadphoneModel(String(format: "%04x", parts[0]["Product ID"] as? Int ?? 0))
            if let single = battery("Single") {
                AirBatteryModel.updateDevice(Device(deviceID: id, deviceType: model == "Headphones" ? model : "ap_case", deviceName: name, deviceModel: model, batteryLevel: Int(single.level), isCharging: single.charging, lastUpdate: Date().timeIntervalSince1970))
            } else {
                let none: (level: UInt8, charging: Int) = (255, 0)
                let both = battery("Combined") ?? none
                bleBattery.updateHeadphones(name: name, id: id, model: model, left: battery("Left") ?? both, right: battery("Right") ?? both, chargingCase: battery("Case") ?? none)
            }
        }
    }
}

extension AirBatteryModel {
    private static var onWidgets: [Device] = []

    /// Reloads the widgets, only when they would show something else.
    static func updateWidgets() {
        DispatchQueue.main.async {
            writeData()
            if ud.integer(forKey: "widgetInterval") == -1 { return }
            let now = Date().timeIntervalSince1970
            var devices = getAll()
            if InternalBattery.status.hasBattery { devices.append(ib2ab(InternalBattery.status)) }
            for file in getFiles(withExtension: "json", in: ncFolder) { devices += ncGetAll(url: file) }
            for i in devices.indices {
                devices[i].lastUpdate = now - devices[i].lastUpdate > 600 ? 1 : 0 // the widgets mark a device not seen for 10 minutes
                devices[i].realUpdate = 0
            }
            if devices == onWidgets { return }
            onWidgets = devices
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
