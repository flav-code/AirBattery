//
//  widgetBundle.swift
//  widget
//
//  Created by apple on 2024/2/18.
//

import WidgetKit
import SwiftUI
import WidgetKitPrivate

extension View {
    @ViewBuilder
    func widgetBackground() -> some View {
        if #available(macOS 26.0, *) {
            // Nothing over the blur that blurredBackground() asks for.
            containerBackground(.clear, for: .widget)
        } else if #available(macOS 14.0, *) {
            containerBackground(Color("WidgetBackground"), for: .widget)
        } else {
            background(Color("WidgetBackground"))
        }
    }
    
    // Keeps a ring bright when the desktop dims and tints its widgets.
    @ViewBuilder
    func accented() -> some View {
        if #available(macOS 13.0, *) { widgetAccentable() } else { self }
    }
}

extension WidgetConfiguration {
    func disableContentMarginsIfNeeded() -> some WidgetConfiguration {
        if #available(macOS 12.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
    
    func blurredBackground() -> some WidgetConfiguration {
        if #available(macOS 26.0, *) {
            return self.preferredBackgroundStyle(.blur)
        } else {
            return self
        }
    }
    
    func supportFamily() -> some WidgetConfiguration {
        if #available(macOS 14, *) {
            return self.supportedFamilies([.systemLarge, .systemMedium])
        } else {
            return self.supportedFamilies([.systemLarge, .systemMedium, .systemSmall])
        }
    }
}

@main
struct widgetBundle: WidgetBundle {
    var body: some Widget {
        widgets()
    }
    
    func widgets() -> some Widget {
        if #available(macOS 14, *) {
            return WidgetBundleBuilder.buildBlock(batteryWidget(), batteryWidget2New(), batteryWidget2(), batteryWidget3())
        } else {
            return WidgetBundleBuilder.buildBlock(batteryWidget(), batteryWidget2(), batteryWidget3())
        }
    }
}
