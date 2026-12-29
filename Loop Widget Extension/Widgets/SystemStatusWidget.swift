//
//  SystemStatusWidget.swift
//  Loop
//
//  Created by Noah Brauner on 8/15/22.
//  Copyright © 2022 LoopKit Authors. All rights reserved.
//

import LoopKit
import LoopKitUI
import LoopUI
import SwiftUI
import WidgetKit

struct SystemStatusWidgetEntryView: View {
    @Environment(\.widgetFamily) private var widgetFamily
    @Environment(\.widgetRenderingMode) private var widgetRenderingMode
    
    var entry: StatusWidgetTimelimeEntry
    
    var freshness: LoopCompletionFreshness {
        var age: TimeInterval
        
        if entry.closeLoop {
            let lastLoopCompleted = entry.lastLoopCompleted ?? Date().addingTimeInterval(.minutes(16))
            age = abs(min(0, lastLoopCompleted.timeIntervalSinceNow))
        } else {
            let mostRecentGlucoseDataDate = entry.mostRecentGlucoseDataDate ?? Date().addingTimeInterval(.minutes(16))
            let mostRecentPumpDataDate = entry.mostRecentPumpDataDate ?? Date().addingTimeInterval(.minutes(16))
            age = max(abs(min(0, mostRecentPumpDataDate.timeIntervalSinceNow)), abs(min(0, mostRecentGlucoseDataDate.timeIntervalSinceNow)))
        }
        
        return LoopCompletionFreshness(age: age)
    }

    var body: some View {
        Group {
            if widgetFamily == .systemSmall {
                smallLayout
            } else {
                mediumLayout
            }
        }
        .foregroundColor(entry.contextIsStale ? .staleGray : nil)
        .padding(5)
        // Sara's Pancreas: no animation between timeline entries (old and new values were drawn over each other)
        .animation(nil, value: entry.date)
        .widgetBackground()
    }

    private var glucoseAgeText: String {
        guard let fetchedAt = entry.glucoseFetchedAt, let glucoseDate = entry.currentGlucose?.startDate else {
            return ""
        }
        return ageString(from: glucoseDate, to: max(fetchedAt, entry.date))
    }

    private var loopCircle: some View {
        LoopCircleView(closedLoop: entry.closeLoop, freshness: freshness)
            .environment(\.loopStatusColorPalette, .loopStatus)
            .disabled(entry.contextIsStale)
    }

    // Standard Loop small widget (same layout as stock Loop)
    private var smallLayout: some View {
        VStack(alignment: .center, spacing: 5) {
            HStack(alignment: .center, spacing: 0) {
                loopCircle
                    .frame(maxWidth: .infinity, alignment: .center)

                GlucoseView(entry: entry)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .frame(maxHeight: .infinity, alignment: .center)
            .padding(.vertical, 5)
            .containerRelativeBackground()

            HStack(alignment: .center, spacing: 0) {
                PumpView(entry: entry)
                    .frame(maxWidth: .infinity, alignment: .center)

                EventualGlucoseView(entry: entry)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .frame(maxHeight: .infinity, alignment: .center)
            .padding(.vertical, 5)
            .containerRelativeBackground()
        }
    }

    // Sara's Pancreas medium widget: glucose + 3h chart on the left, IOB/COB and three buttons on the right
    private var mediumLayout: some View {
        HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 8) {
                    loopCircle

                    GlucoseView(entry: entry)

                    Spacer(minLength: 0)

                    Text(glucoseAgeText)
                        .font(.footnote)
                        .foregroundColor(Color(UIColor.secondaryLabel))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.identity)
                }
                .padding(.horizontal, 4)

                Group {
                    if let unit = entry.unit {
                        WidgetGlucoseChartView(
                            samples: entry.glucoseHistory,
                            unit: unit,
                            historyInterval: StatusWidgetTimelineProvider.chartHistoryInterval,
                            isStale: entry.glucoseIsStale
                        )
                    } else {
                        PumpView(entry: entry)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(4)
                .containerRelativeBackground()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(alignment: .center, spacing: 5) {
                HStack(alignment: .center, spacing: 5) {
                    statTile(title: "IOB", value: iobString, color: .insulin)
                    statTile(title: "COB", value: cobString, color: .carbs)
                }

                HStack(alignment: .center, spacing: 5) {
                    DeeplinkView(destination: .carbEntry(nil))

                    DeeplinkView(destination: .bolus)

                    DeeplinkView(destination: .customPresets, isActive: entry.customPresetActive)
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }

    private func statTile(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.footnote)
                .foregroundColor(Color(UIColor.secondaryLabel))
            Text(value)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(entry.contextIsStale ? .staleGray : color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .padding(5)
        .containerRelativeBackground()
    }

    private static let iobFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 1
        f.maximumFractionDigits = 1
        return f
    }()

    private var iobString: String {
        guard let iob = entry.activeInsulin, let text = Self.iobFormatter.string(from: NSNumber(value: iob)) else {
            return "– U"
        }
        return "\(text) U"
    }

    private var cobString: String {
        guard let cob = entry.carbsOnBoard else {
            return "– g"
        }
        return "\(Int(cob.rounded())) g"
    }

    private func ageString(from: Date, to: Date) -> String {
        let minutes = max(0, Int(to.timeIntervalSince(from) / 60))
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h"
    }
}

@available(iOS 16.1, *)
struct SystemStatusWidget: Widget {
    let kind: String = "SystemStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StatusWidgetTimelineProvider()) { entry in
            SystemStatusWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Loop Status Widget")
        .description("See your current blood glucose and insulin delivery.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabledIfAvailable()
    }
}
