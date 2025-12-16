//
//  Stealy_Fit_2_4App.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import SwiftUI
import SwiftData

@main
struct Stealy_Fit_ProApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
            .modelContainer(for: [
                WorkoutRecord.self,
                Segment.self,
                SegmentEffort.self,
                UserProfile.self,
                MealLogItem.self,
                Habit.self,
                Client.self,
                SavedWorkoutTemplate.self,  // CHANGED: Use SavedWorkoutTemplate instead
                WorkoutAssignment.self,
                TrainingProgram.self        // ADDED: For program builder
            ])
    }
}
