//
//  Trainview.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 12/10/25.
//

import SwiftUI
import SwiftData
import MapKit
import CoreLocation
import HealthKit

// ALL MODELS ARE NOW IN DOMAINMODELS.SWIFT - NO DUPLICATES HERE

// MARK: - ACTIVE WORKOUT SESSION
class ActiveWorkoutSession: ObservableObject {
    @Published var workoutType: WorkoutType
    @Published var startTime: Date
    @Published var endTime: Date?
    @Published var elapsedTime: TimeInterval = 0
    @Published var isPaused: Bool = false
    @Published var sections: [WorkoutSection] = []
    @Published var currentSectionIndex: Int = 0
    @Published var currentExerciseIndex: Int = 0
    @Published var notes: String = ""
    
    // GPS tracking (for cardio)
    @Published var distance: Double = 0 // meters
    @Published var pace: Double = 0 // min/km
    @Published var route: [CLLocationCoordinate2D] = []
    
    // Heart rate (from HealthKit)
    @Published var heartRate: Int = 0
    @Published var calories: Int = 0
    
    init(workoutType: WorkoutType) {
        self.workoutType = workoutType
        self.startTime = Date()
    }
    
    var isCardio: Bool {
        workoutType.needsGPS
    }
    
    var currentSection: WorkoutSection? {
        guard currentSectionIndex < sections.count else { return nil }
        return sections[currentSectionIndex]
    }
    
    var currentExercise: Exercise? {
        guard let section = currentSection,
              currentExerciseIndex < section.exercises.count else { return nil }
        return section.exercises[currentExerciseIndex]
    }
}

// MARK: - TIMER STATE (Everfit-style)
@MainActor
final class TimerState: ObservableObject {
    @Published var elapsed: TimeInterval = 0
    @Published var isRunning = false
    @Published var restTimeRemaining: Int = 0
    @Published var showRestTimer: Bool = false
    
    private var timer: Timer?
    private var startTime: Date?
    private var accumulatedTime: TimeInterval = 0
    private var restTimer: Timer?
    
    func startTimer() {
        guard !isRunning else { return }
        isRunning = true
        startTime = Date()
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let start = self.startTime else { return }
            Task { @MainActor in
                self.elapsed = self.accumulatedTime + Date().timeIntervalSince(start)
            }
        }
    }
    
    func pauseTimer() {
        guard isRunning else { return }
        isRunning = false
        if let start = startTime {
            accumulatedTime += Date().timeIntervalSince(start)
        }
        timer?.invalidate()
        timer = nil
        startTime = nil
    }
    
    func resetTimer() {
        pauseTimer()
        elapsed = 0
        accumulatedTime = 0
    }
    
    func startRestTimer(seconds: Int) {
        restTimeRemaining = seconds
        showRestTimer = true
        
        restTimer?.invalidate()
        restTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                self.restTimeRemaining -= 1
                if self.restTimeRemaining <= 0 {
                    self.restTimer?.invalidate()
                    self.showRestTimer = false
                }
            }
        }
    }
    
    func skipRest() {
        restTimer?.invalidate()
        showRestTimer = false
        restTimeRemaining = 0
    }
}

// MARK: - LOCATION MANAGER (GPS Tracking)
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    @Published var userLocation: CLLocationCoordinate2D?
    @Published var route: [CLLocationCoordinate2D] = []
    @Published var distance: Double = 0 // meters
    @Published var pace: Double = 0 // min/km
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
    }
    
    func startTracking() {
        locationManager.startUpdatingLocation()
        route = []
        distance = 0
    }
    
    func stopTracking() {
        locationManager.stopUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        DispatchQueue.main.async {
            self.userLocation = location.coordinate
            self.route.append(location.coordinate)
            
            if self.route.count > 1 {
                let previousLocation = CLLocation(
                    latitude: self.route[self.route.count - 2].latitude,
                    longitude: self.route[self.route.count - 2].longitude
                )
                self.distance += location.distance(from: previousLocation)
                
                // Calculate pace (min/km)
                if self.distance > 0 {
                    let timeInMinutes = Date().timeIntervalSince(location.timestamp) / 60
                    let distanceInKm = self.distance / 1000
                    if distanceInKm > 0 {
                        self.pace = timeInMinutes / distanceInKm
                    }
                }
            }
        }
    }
}

// MARK: - MAIN TRAIN VIEW
struct Trainview: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var timerState = TimerState()
    @StateObject private var locationManager = LocationManager()
    @State private var showWorkoutPicker = false
    @State private var activeSession: ActiveWorkoutSession?
    @State private var showWorkoutLibrary = false
    @State private var showCreateWorkout = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                if let session = activeSession {
                    ActiveWorkoutView(
                        session: session,
                        timerState: timerState,
                        locationManager: locationManager,
                        onFinish: {
                            saveWorkout()
                            activeSession = nil
                        },
                        onCancel: {
                            activeSession = nil
                        }
                    )
                } else {
                    TrainHomeView(
                        onQuickStart: { type in
                            startWorkout(type: type)
                        },
                        onWorkoutLibrary: {
                            showWorkoutLibrary = true
                        },
                        onCreateWorkout: {
                            showCreateWorkout = true
                        }
                    )
                }
            }
            .navigationTitle("Train")
            .navigationBarTitleDisplayMode(.large)
        }
    }
    
    private func startWorkout(type: WorkoutType, template: WorkoutTemplate? = nil) {
        let session = ActiveWorkoutSession(workoutType: type)
        
        if let template = template {
            session.sections = template.sections
        }
        
        activeSession = session
        timerState.startTimer()
        
        if type.needsGPS {
            locationManager.startTracking()
        }
    }
    
    private func saveWorkout() {
        guard let session = activeSession else { return }
        
        timerState.pauseTimer()
        if session.isCardio {
            locationManager.stopTracking()
        }
        
        // Save to SwiftData (WorkoutRecord model from your existing code)
        // This will integrate with your existing Dashboard
        
        timerState.resetTimer()
    }
}

// MARK: - TRAIN HOME VIEW (Quick Start + Library)
struct TrainHomeView: View {
    let onQuickStart: (WorkoutType) -> Void
    let onWorkoutLibrary: () -> Void
    let onCreateWorkout: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Quick Start Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Quick Start")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    // Cardio Options
                    WorkoutCategorySection(
                        title: "Cardio",
                        workoutTypes: [.run, .bike, .walk, .swim, .rowing, .elliptical, .stairClimber],
                        onSelect: onQuickStart
                    )
                    
                    // Strength Options
                    WorkoutCategorySection(
                        title: "Strength",
                        workoutTypes: [.weightTraining, .bodyweight, .crossfit],
                        onSelect: onQuickStart
                    )
                    
                    // Other Options
                    WorkoutCategorySection(
                        title: "Other",
                        workoutTypes: [.hiit, .circuit, .yoga, .stretching, .boxing],
                        onSelect: onQuickStart
                    )
                }
                .padding()
                
                // Workout Library Button
                Button(action: onWorkoutLibrary) {
                    HStack {
                        Image(systemName: "books.vertical.fill")
                        Text("Workout Library")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [Color.blue, Color.purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
                }
                .padding(.horizontal)
                
                // Create Custom Workout Button
                Button(action: onCreateWorkout) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Create Custom Workout")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [Color.orange, Color.red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
                }
                .padding(.horizontal)
            }
            .padding(.top)
        }
    }
}

// MARK: - WORKOUT CATEGORY SECTION
struct WorkoutCategorySection: View {
    let title: String
    let workoutTypes: [WorkoutType]
    let onSelect: (WorkoutType) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(workoutTypes, id: \.self) { type in
                    WorkoutTypeCard(type: type, onTap: {
                        onSelect(type)
                    })
                }
            }
        }
    }
}

// MARK: - WORKOUT TYPE CARD
struct WorkoutTypeCard: View {
    let type: WorkoutType
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.system(size: 32))
                    .foregroundColor(type.color)
                
                Text(type.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 100)
            .background(type.color.opacity(0.1))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(type.color.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - ACTIVE WORKOUT VIEW (During Workout)
struct ActiveWorkoutView: View {
    @ObservedObject var session: ActiveWorkoutSession
    @ObservedObject var timerState: TimerState
    @ObservedObject var locationManager: LocationManager
    let onFinish: () -> Void
    let onCancel: () -> Void
    
    @State private var showFinishSheet = false
    @State private var showCancelAlert = false
    
    var body: some View {
        VStack(spacing: 0) {
            // TIMER HEADER (Always visible - Everfit style)
            TimerHeader(
                workoutType: session.workoutType,
                elapsed: timerState.elapsed,
                isRunning: timerState.isRunning,
                onPlayPause: {
                    if timerState.isRunning {
                        timerState.pauseTimer()
                    } else {
                        timerState.startTimer()
                    }
                },
                onFinish: {
                    showFinishSheet = true
                }
            )
            
            // MAIN CONTENT
            ScrollView {
                VStack(spacing: 20) {
                    // GPS MAP (for cardio workouts)
                    if session.isCardio {
                        CardioStatsView(
                            distance: locationManager.distance,
                            pace: locationManager.pace,
                            heartRate: session.heartRate,
                            route: locationManager.route,
                            userLocation: locationManager.userLocation
                        )
                    }
                    
                    // EXERCISE LIST (for strength workouts)
                    if !session.sections.isEmpty {
                        ExerciseListView(
                            session: session,
                            timerState: timerState
                        )
                    }
                    
                    // NOTES FIELD
                    NotesFieldView(notes: $session.notes)
                }
                .padding()
            }
            
            // REST TIMER OVERLAY
            if timerState.showRestTimer {
                RestTimerOverlay(
                    timeRemaining: timerState.restTimeRemaining,
                    onSkip: {
                        timerState.skipRest()
                    }
                )
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    showCancelAlert = true
                }
                .foregroundColor(.red)
            }
        }
        .alert("Cancel Workout?", isPresented: $showCancelAlert) {
            Button("Keep Going", role: .cancel) { }
            Button("End Workout", role: .destructive) {
                onCancel()
            }
        }
        .sheet(isPresented: $showFinishSheet) {
            FinishWorkoutSheet(
                session: session,
                timerState: timerState,
                onSave: onFinish
            )
        }
    }
}

// MARK: - TIMER HEADER
struct TimerHeader: View {
    let workoutType: WorkoutType
    let elapsed: TimeInterval
    let isRunning: Bool
    let onPlayPause: () -> Void
    let onFinish: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: workoutType.icon)
                    .font(.title2)
                    .foregroundColor(workoutType.color)
                
                Text(workoutType.rawValue)
                    .font(.headline)
                
                Spacer()
                
                Button(action: onFinish) {
                    Text("Finish")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.green)
                        .cornerRadius(20)
                }
            }
            
            // LARGE TIMER DISPLAY
            Text(formatTime(elapsed))
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .monospacedDigit()
            
            // PLAY/PAUSE BUTTON
            Button(action: onPlayPause) {
                Image(systemName: isRunning ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(workoutType.color)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

// MARK: - CARDIO STATS VIEW
struct CardioStatsView: View {
    let distance: Double
    let pace: Double
    let heartRate: Int
    let route: [CLLocationCoordinate2D]
    let userLocation: CLLocationCoordinate2D?
    
    var body: some View {
        VStack(spacing: 16) {
            // STATS ROW
            HStack(spacing: 20) {
                StatCard(
                    title: "Distance",
                    value: String(format: "%.2f km", distance / 1000),
                    icon: "arrow.left.and.right",
                    color: .blue
                )
                
                StatCard(
                    title: "Pace",
                    value: String(format: "%.1f min/km", pace),
                    icon: "gauge",
                    color: .green
                )
                
                if heartRate > 0 {
                    StatCard(
                        title: "Heart Rate",
                        value: "\(heartRate) bpm",
                        icon: "heart.fill",
                        color: .red
                    )
                }
            }
            
            // MAP VIEW
            if !route.isEmpty, let userLocation = userLocation {
                Map(position: .constant(.region(MKCoordinateRegion(
                    center: userLocation,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                )))) {
                    MapPolyline(coordinates: route)
                        .stroke(.blue, lineWidth: 4)
                    
                    Annotation("", coordinate: userLocation) {
                        Circle()
                            .fill(.blue)
                            .frame(width: 12, height: 12)
                            .overlay(
                                Circle()
                                    .stroke(.white, lineWidth: 2)
                            )
                    }
                }
                .frame(height: 250)
                .cornerRadius(16)
            }
        }
    }
}

// MARK: - STAT CARD
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - EXERCISE LIST VIEW
struct ExerciseListView: View {
    @ObservedObject var session: ActiveWorkoutSession
    @ObservedObject var timerState: TimerState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(session.sections.indices, id: \.self) { sectionIndex in
                let section = session.sections[sectionIndex]
                
                VStack(alignment: .leading, spacing: 12) {
                    // SECTION HEADER
                    HStack {
                        Text(section.name)
                            .font(.headline)
                        
                        Spacer()
                        
                        Text(section.type.rawValue)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.2))
                            .cornerRadius(8)
                    }
                    
                    // EXERCISES
                    ForEach(section.exercises.indices, id: \.self) { exerciseIndex in
                        ExerciseCard(
                            exercise: section.exercises[exerciseIndex],
                            onComplete: {
                                // Mark set as complete
                                session.sections[sectionIndex].exercises[exerciseIndex].isCompleted.toggle()
                                
                                // Start rest timer
                                let restTime = section.exercises[exerciseIndex].restTime
                                if restTime > 0 {
                                    timerState.startRestTimer(seconds: restTime)
                                }
                            }
                        )
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(16)
            }
        }
    }
}

// MARK: - EXERCISE CARD
struct ExerciseCard: View {
    let exercise: Exercise
    let onComplete: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // CHECKMARK
            Button(action: onComplete) {
                Image(systemName: exercise.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(exercise.isCompleted ? .green : .gray)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(.headline)
                
                HStack(spacing: 16) {
                    if !exercise.sets.description.isEmpty {
                        Label("\(exercise.sets) sets", systemImage: "repeat")
                            .font(.caption)
                    }
                    
                    if !exercise.reps.isEmpty {
                        Label(exercise.reps, systemImage: "number")
                            .font(.caption)
                    }
                    
                    if !exercise.weight.isEmpty {
                        Label(exercise.weight, systemImage: "scalemass")
                            .font(.caption)
                    }
                }
                .foregroundColor(.secondary)
                
                if exercise.restTime > 0 {
                    Text("Rest: \(exercise.restTime)s")
                        .font(.caption2)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
}

// MARK: - REST TIMER OVERLAY
struct RestTimerOverlay: View {
    let timeRemaining: Int
    let onSkip: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Rest")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("\(timeRemaining)")
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .monospacedDigit()
            
            Button("Skip Rest") {
                onSkip()
            }
            .font(.headline)
            .foregroundColor(.white)
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
            .background(Color.blue)
            .cornerRadius(25)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .transition(.opacity)
    }
}

// MARK: - NOTES FIELD VIEW
struct NotesFieldView: View {
    @Binding var notes: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Workout Notes", systemImage: "note.text")
                .font(.headline)
            
            TextEditor(text: $notes)
                .frame(height: 100)
                .padding(8)
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
        }
    }
}

// MARK: - FINISH WORKOUT SHEET
struct FinishWorkoutSheet: View {
    @ObservedObject var session: ActiveWorkoutSession
    @ObservedObject var timerState: TimerState
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // SUMMARY STATS
                    VStack(spacing: 16) {
                        Text("Workout Complete!")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        HStack(spacing: 20) {
                            StatCard(
                                title: "Duration",
                                value: formatTime(timerState.elapsed),
                                icon: "clock.fill",
                                color: .blue
                            )
                            
                            if session.isCardio {
                                StatCard(
                                    title: "Distance",
                                    value: String(format: "%.2f km", session.distance / 1000),
                                    icon: "arrow.left.and.right",
                                    color: .green
                                )
                            }
                            
                            StatCard(
                                title: "Calories",
                                value: "\(session.calories)",
                                icon: "flame.fill",
                                color: .orange
                            )
                        }
                    }
                    .padding()
                    
                    // SAVE BUTTON
                    Button(action: {
                        onSave()
                        dismiss()
                    }) {
                        Text("Save Workout")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(16)
                    }
                    .padding(.horizontal)
                }
                .padding(.top)
            }
            .navigationTitle("Workout Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}
