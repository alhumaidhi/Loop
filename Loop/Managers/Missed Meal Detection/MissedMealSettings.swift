//
//  MissedMealSettings.swift
//  Loop
//
//  Created by Anna Quinlan on 11/28/22.
//  Copyright © 2022 LoopKit Authors. All rights reserved.
//

import Foundation

public struct MissedMealSettings {
    /// Minimum grams of unannounced carbs that must be detected for a notification to be delivered
    public static let minCarbThreshold: Double = 15 // grams
    /// Maximum grams of unannounced carbs that the algorithm will search for
    public static let maxCarbThreshold: Double = 80 // grams
    /// Minimum threshold for glucose rise over the detection window
    static let glucoseRiseThreshold = 2.0 // mg/dL/m
    /// Minimum time from now that must have passed for the meal to be detected
    public static let minRecency = TimeInterval(minutes: 15)
    /// Maximum time from now that a meal can be detected
    public static let maxRecency = TimeInterval(hours: 2)
    /// Maximum delay allowed in missed meal notification time to avoid
    /// notifying the user during an autobolus
    public static let maxNotificationDelay = TimeInterval(minutes: 4)
}

/// Sara's Pancreas: earlier missed meal alerts. These only send a notification; they never dose.
enum SaraMissedMealSettings {
    /// Fast rule: an unexplained rise of at least this much (mg/dL) over the newest 5-minute bucket
    static let fastRise: Double = 10
    static let fastBuckets = 1
    /// Slow rule: an unexplained rise of at least this much (mg/dL) over the newest three buckets (15 minutes)
    static let slowRise: Double = 20
    static let slowBuckets = 3
    /// The early rules are skipped when entered carbs were modeled to change glucose by this much (mg/dL) in the last 15 minutes
    static let maxRecentCarbEffect: Double = 1
    /// Carb amount (g) suggested by an early alert; the user edits it before saving (small snacks, coffee)
    static let earlyAlertCarbs: Double = 10
    /// Minimum time between two missed meal notifications
    static let minNotificationSpacing = TimeInterval(hours: 1)
}
