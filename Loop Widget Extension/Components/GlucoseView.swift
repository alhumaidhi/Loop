//
//  GlucoseView.swift
//  Loop
//
//  Created by Noah Brauner on 8/15/22.
//  Copyright © 2022 LoopKit Authors. All rights reserved.
//

import SwiftUI
import LoopKit
import LoopCore

struct GlucoseView: View {
    var entry: StatusWidgetTimelimeEntry
    
    // Sara's Pancreas: each text keeps one identity whatever the data is, and changes without a
    // transition, so WidgetKit never cross-fades an old and a new value on top of each other.
    private var glucoseText: String {
        if !entry.glucoseIsStale,
           let glucoseQuantity = entry.currentGlucose?.quantity,
           let unit = entry.unit,
           let glucoseString = NumberFormatter.glucoseFormatter(for: unit).string(from: glucoseQuantity.doubleValue(for: unit)) {
            return glucoseString
        }
        return "---"
    }

    private var deltaText: String {
        let unitString = entry.unit?.localizedShortUnitString ?? "-"
        guard let delta = entry.delta, let unit = entry.unit else {
            return unitString
        }
        let deltaValue = delta.doubleValue(for: unit)
        let numberFormatter = NumberFormatter.glucoseFormatter(for: unit)
        let deltaString = (deltaValue < 0 ? "-" : "+") + (numberFormatter.string(from: abs(deltaValue)) ?? "")
        return deltaString + " " + unitString
    }

    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            HStack(spacing: 2) {
                Text(glucoseText)
                    .font(.system(size: 24, weight: .heavy, design: .default))
                    .lineLimit(1)
                    .fixedSize()
                    .contentTransition(.identity)

                if let trendImage = entry.sensor?.trendType?.image {
                    Image(uiImage: trendImage)
                        .renderingMode(.template)
                        .transition(.identity)
                }
            }
            .foregroundColor(entry.glucoseStatusIsStale ? .staleGray : .primary)

            Text(deltaText)
                .font(.footnote)
                .lineLimit(1)
                .fixedSize()
                .foregroundColor(entry.glucoseStatusIsStale ? .staleGray : .secondary)
                .contentTransition(.identity)
        }
    }
}
