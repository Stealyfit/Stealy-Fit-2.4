//
//  WorkoutActivity.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation
import ActivityKit
import SwiftUI

@available(iOS 16.2, *)
struct WorkoutAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var elapsed: Int
        var distanceKm: Double
        var paceSecPerKm: Double?
        var heartRate: Int?
        var isPaused: Bool
    }
}

@available(iOS 16.2, *)
enum LiveActivityManager {
    static func start() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let initial = WorkoutAttributes.ContentState(elapsed: 0, distanceKm: 0, paceSecPerKm: nil, heartRate: nil, isPaused: false)
        let attr = WorkoutAttributes()
        do { _ = try Activity.request(attributes: attr, contentState: initial) } catch {}
    }

    static func update(elapsed: Int, distanceKm: Double, paceSecPerKm: Double?, heartRate: Int?, isPaused: Bool) {
        let state = WorkoutAttributes.ContentState(elapsed: elapsed, distanceKm: distanceKm, paceSecPerKm: paceSecPerKm, heartRate: heartRate, isPaused: isPaused)
        for activity in Activity<WorkoutAttributes>.activities {
            Task { await activity.update(using: state) }
        }
    }

    static func end() {
        for activity in Activity<WorkoutAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
