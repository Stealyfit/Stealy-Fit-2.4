//
//  DomainModels.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation
import SwiftData

@Model
final class WorkoutRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var durationSec: Double
    var distanceMeters: Double
    var avgPaceSecPerKm: Double?
    @Attribute(.externalStorage) var pathData: Data?

    init(id: UUID = UUID(),
         date: Date = .now,
         durationSec: Double,
         distanceMeters: Double,
         avgPaceSecPerKm: Double? = nil,
         pathData: Data? = nil) {
        self.id = id
        self.date = date
        self.durationSec = durationSec
        self.distanceMeters = distanceMeters
        self.avgPaceSecPerKm = avgPaceSecPerKm
        self.pathData = pathData
    }
}

@Model
final class Segment {
    @Attribute(.unique) var id: UUID
    var name: String
    var sport: String
    @Attribute(.externalStorage) var pathData: Data
    var lengthMeters: Double
    var createdAt: Date

    init(id: UUID = UUID(), name: String, sport: String = "run", pathData: Data, lengthMeters: Double, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.sport = sport
        self.pathData = pathData
        self.lengthMeters = lengthMeters
        self.createdAt = createdAt
    }
}

@Model
final class SegmentEffort {
    @Attribute(.unique) var id: UUID
    var segmentId: UUID
    var startedAt: Date
    var durationSec: Double

    init(id: UUID = UUID(), segmentId: UUID, startedAt: Date, durationSec: Double) {
        self.id = id
        self.segmentId = segmentId
        self.startedAt = startedAt
        self.durationSec = durationSec
    }
}

@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var calorieGoal: Double
    var proteinGoalG: Double
    var carbsGoalG: Double
    var fatGoalG: Double

    init(id: UUID = UUID(),
         name: String = "You",
         calorieGoal: Double = 2200,
         proteinGoalG: Double = 140,
         carbsGoalG: Double = 240,
         fatGoalG: Double = 70) {
        self.id = id
        self.name = name
        self.calorieGoal = calorieGoal
        self.proteinGoalG = proteinGoalG
        self.carbsGoalG = carbsGoalG
        self.fatGoalG = fatGoalG
    }
}

@Model
final class MealLogItem {
    @Attribute(.unique) var id: UUID
    var date: Date
    var name: String
    var calories: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var source: String

    init(id: UUID = UUID(),
         date: Date = .now,
         name: String,
         calories: Double,
         proteinG: Double,
         carbsG: Double,
         fatG: Double,
         source: String = "manual") {
        self.id = id
        self.date = date
        self.name = name
        self.calories = calories
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.source = source
    }
}

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var title: String
    var cadence: String
    var isActive: Bool
    var streakCount: Int
    var lastCompletedAt: Date?
    
    init(id: UUID = UUID(), title: String, cadence: String = "daily", isActive: Bool = true, streakCount: Int = 0, lastCompletedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.cadence = cadence
        self.isActive = isActive
        self.streakCount = streakCount
        self.lastCompletedAt = lastCompletedAt
    }
}

// MARK: - Training Support Models
struct WorkoutSession {
    let name: String
    let blocks: [TrainExerciseBlock]
}

struct TrainExerciseBlock: Identifiable {
    let id: String
    let exercise: String
    let sets: Int
    let reps: String
    let load: String?
}

struct HealthSnapshot {
    var lastHeartRate: Int?
    var distanceMeters: Double?
    
    init(lastHeartRate: Int? = nil, distanceMeters: Double? = nil) {
        self.lastHeartRate = lastHeartRate
        self.distanceMeters = distanceMeters
    }
}

// MARK: - CLIENT MODELS (for AssignmentsViews.swift)

@Model
final class Client {
    var id: String
    var name: String
    var email: String?
    var phone: String?
    var notes: String
    var isActive: Bool
    var createdDate: Date
    
    init(id: String = UUID().uuidString,
         name: String,
         email: String? = nil,
         phone: String? = nil,
         notes: String = "",
         isActive: Bool = true,
         createdDate: Date = Date()) {
        self.id = id
        self.name = name
        self.email = email
        self.phone = phone
        self.notes = notes
        self.isActive = isActive
        self.createdDate = createdDate
    }
}

// Assignment Exercise (Codable struct for encoding)
struct AssignmentExercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var sets: Int
    var reps: String
    var rest: String
    var notes: String
}

@Model
final class WorkoutAssignment {
    var id: UUID
    var clientId: String
    var workoutName: String
    var workoutDescription: String
    var scheduledDate: Date
    var completedDate: Date?
    var status: String // "pending", "completed", "in_progress", "skipped"
    var clientNotes: String
    var trainerFeedback: String
    @Attribute(.externalStorage) var exercisesData: Data?
    
    init(clientId: String,
         workoutName: String,
         workoutDescription: String,
         scheduledDate: Date,
         status: String = "pending") {
        self.id = UUID()
        self.clientId = clientId
        self.workoutName = workoutName
        self.workoutDescription = workoutDescription
        self.scheduledDate = scheduledDate
        self.status = status
        self.clientNotes = ""
        self.trainerFeedback = ""
    }
    
    var exercises: [AssignmentExercise] {
        get {
            guard let data = exercisesData else { return [] }
            return (try? JSONDecoder().decode([AssignmentExercise].self, from: data)) ?? []
        }
    }
    
    func setExercises(_ exercises: [AssignmentExercise]) {
        self.exercisesData = try? JSONEncoder().encode(exercises)
    }
}

// MARK: - NEW EVERFIT-STYLE WORKOUT MODELS

// WORKOUT TYPE - All workout categories
enum WorkoutType: String, CaseIterable, Codable {
    case run = "Run"
    case bike = "Bike"
    case walk = "Walk"
    case swim = "Swim"
    case rowing = "Rowing"
    case elliptical = "Elliptical"
    case stairClimber = "Stair Climber"
    case weightTraining = "Weight Training"
    case bodyweight = "Bodyweight"
    case crossfit = "CrossFit"
    case hiit = "HIIT"
    case circuit = "Circuit Training"
    case yoga = "Yoga"
    case stretching = "Stretching"
    case boxing = "Boxing"
    case customActivity = "Custom Activity"
    
    var icon: String {
        switch self {
        case .run: return "figure.run"
        case .bike: return "bicycle"
        case .walk: return "figure.walk"
        case .swim: return "figure.pool.swim"
        case .rowing: return "figure.rowing"
        case .elliptical: return "figure.elliptical"
        case .stairClimber: return "figure.stairs"
        case .weightTraining: return "dumbbell.fill"
        case .bodyweight: return "figure.strengthtraining.traditional"
        case .crossfit: return "figure.cross.training"
        case .hiit: return "bolt.fill"
        case .circuit: return "arrow.triangle.2.circlepath"
        case .yoga: return "figure.yoga"
        case .stretching: return "figure.flexibility"
        case .boxing: return "figure.boxing"
        case .customActivity: return "plus.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .run, .walk: return .blue
        case .bike: return .green
        case .swim: return .cyan
        case .rowing, .elliptical, .stairClimber: return .indigo
        case .weightTraining, .bodyweight, .crossfit: return .orange
        case .hiit, .circuit: return .red
        case .yoga, .stretching: return .purple
        case .boxing: return .pink
        case .customActivity: return .gray
        }
    }
    
    var needsGPS: Bool {
        [.run, .bike, .walk].contains(self)
    }
}

enum WorkoutSectionType: String, Codable {
    case regular = "Regular"
    case interval = "Interval"
    case amrap = "AMRAP"
    case timed = "Timed"
    case superset = "Superset"
}

struct Exercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var sets: Int
    var reps: String
    var weight: String
    var restTime: Int
    var notes: String
    var videoURL: String?
    var isCompleted: Bool = false
    var completedSets: [ExerciseSet] = []
    
    struct ExerciseSet: Identifiable, Codable {
        var id = UUID()
        var reps: Int
        var weight: Double
        var rpe: Int?
        var notes: String = ""
    }
}

struct WorkoutSection: Identifiable, Codable {
    var id = UUID()
    var name: String
    var type: WorkoutSectionType
    var exercises: [Exercise]
    var duration: Int?
    var rounds: Int?
}

// WORKOUT TEMPLATE - Simple struct (NOT @Model)
struct WorkoutTemplate: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var description: String
    var workoutType: WorkoutType
    var sections: [WorkoutSection]
    var estimatedDuration: Int // minutes
    var difficulty: String // "Beginner", "Intermediate", "Advanced"
    var createdBy: String? // Trainer name/ID
    var createdDate: Date = Date()
    
    init(
        id: UUID = UUID(),
        name: String,
        description: String,
        workoutType: WorkoutType,
        sections: [WorkoutSection],
        estimatedDuration: Int,
        difficulty: String,
        createdBy: String? = nil
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.workoutType = workoutType
        self.sections = sections
        self.estimatedDuration = estimatedDuration
        self.difficulty = difficulty
        self.createdBy = createdBy
    }
}

// SAVED WORKOUT TEMPLATE - SwiftData @Model version
@Model
final class SavedWorkoutTemplate {
    var id: UUID
    var name: String
    var workoutDescription: String
    var workoutTypeRaw: String
    var sectionsData: Data // Encoded [WorkoutSection]
    var estimatedDuration: Int
    var difficulty: String
    var createdBy: String?
    var createdDate: Date
    
    init(from template: WorkoutTemplate) {
        self.id = template.id
        self.name = template.name
        self.workoutDescription = template.description
        self.workoutTypeRaw = template.workoutType.rawValue
        self.sectionsData = (try? JSONEncoder().encode(template.sections)) ?? Data()
        self.estimatedDuration = template.estimatedDuration
        self.difficulty = template.difficulty
        self.createdBy = template.createdBy
        self.createdDate = template.createdDate
    }
    
    func toWorkoutTemplate() -> WorkoutTemplate {
        let sections = (try? JSONDecoder().decode([WorkoutSection].self, from: sectionsData)) ?? []
        let type = WorkoutType(rawValue: workoutTypeRaw) ?? .customActivity
        
        return WorkoutTemplate(
            id: id,
            name: name,
            description: workoutDescription,
            workoutType: type,
            sections: sections,
            estimatedDuration: estimatedDuration,
            difficulty: difficulty,
            createdBy: createdBy
        )
    }
}

// PROGRAM WORKOUT - For training programs
struct ProgramWorkout: Codable, Identifiable {
    var id = UUID()
    var week: Int
    var day: Int
    var workoutTemplate: WorkoutTemplate
    var isCompleted: Bool = false
    var completedDate: Date?
}

// TRAINING PROGRAM - SwiftData @Model version
@Model
final class TrainingProgram {
    var id: UUID
    var name: String
    var programDescription: String
    var durationWeeks: Int
    var workoutsData: Data // Encoded [ProgramWorkout]
    var assignedToClientID: String?
    var createdBy: String // Trainer ID
    var createdDate: Date
    
    init(
        name: String,
        description: String,
        durationWeeks: Int,
        workouts: [ProgramWorkout] = [],
        assignedToClientID: String? = nil,
        createdBy: String
    ) {
        self.id = UUID()
        self.name = name
        self.programDescription = description
        self.durationWeeks = durationWeeks
        self.workoutsData = (try? JSONEncoder().encode(workouts)) ?? Data()
        self.assignedToClientID = assignedToClientID
        self.createdBy = createdBy
        self.createdDate = Date()
    }
    
    var workouts: [ProgramWorkout] {
        get {
            (try? JSONDecoder().decode([ProgramWorkout].self, from: workoutsData)) ?? []
        }
        set {
            workoutsData = (try? JSONEncoder().encode(newValue)) ?? Data()
        }
    }
}

// Need Color import for WorkoutType.color property
import SwiftUI
