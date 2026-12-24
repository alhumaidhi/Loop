//
//  LoopCoreConstants.swift
//  LoopCore
//
//  Created by Pete Schwamb on 10/16/20.
//  Copyright © 2020 LoopKit Authors. All rights reserved.
//

import Foundation
import LoopKit

public typealias DefaultAbsorptionTimes = (fast: TimeInterval, medium: TimeInterval, slow: TimeInterval)

public enum LoopCoreConstants {
    /// The amount of time in the future a glucose value should be considered valid
    public static let futureGlucoseDataInterval = TimeInterval(minutes: 5)

    /// How old glucose and pump data can be for the algorithm to run; matches LoopAlgorithm's limit
    public static let inputDataRecencyInterval = TimeInterval(minutes: 15)

    /// The longest a carb entry can take to absorb; matches LoopAlgorithm's limit
    public static let maximumCarbAbsorptionTimeInterval = TimeInterval(hours: 10)

    // Sara's Pancreas: GLP-1 slows absorption, so presets are 3h / 4h / 6h with 4h (medium) pre-selected
    public static let defaultCarbAbsorptionTimes: DefaultAbsorptionTimes = (fast: .hours(3), medium: .hours(4), slow: .hours(6))

    /// How much historical glucose to include in a dosing decision
    /// Somewhat arbitrary, but typical maximum visible in bolus glucose preview
    public static let dosingDecisionHistoricalGlucoseInterval = TimeInterval(hours: 2)
}
