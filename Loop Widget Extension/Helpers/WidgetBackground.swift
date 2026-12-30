//
//  WidgetBackground.swift
//  Loop Widget Extension
//
//  Created by Cameron Ingham on 6/26/23.
//  Copyright © 2023 LoopKit Authors. All rights reserved.
//

import SwiftUI

extension View {
    @ViewBuilder
    func widgetBackground() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            // Sara's Pancreas: the background is just the colour. `background { ... }` here applied to
            // the whole view, so the widget's content was drawn a second time behind itself.
            containerBackground(for: .widget) {
                Color.widgetBackground
            }
        } else {
            background { Color.widgetBackground }
        }
    }
    
    @ViewBuilder
    func containerRelativeBackground(color: Color = .widgetSecondaryBackground) -> some View {
        background(
            ContainerRelativeShape()
                .fill(color)
        )
    }
}
