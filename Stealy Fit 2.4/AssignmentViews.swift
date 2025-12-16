//
//  AssignmentsViews.swift
//  Stealy Fit 2.4
//
//  Workout assignment and detail views
//

import SwiftUI
import SwiftData

// MARK: - Assign Workout View
struct AssignWorkoutView: View {
    let client: Client
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    
    @State private var workoutName = ""
    @State private var workoutDescription = ""
    @State private var scheduledDate = Date()
    @State private var exercises: [AssignmentExercise] = []
    @State private var showingAddExercise = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Workout Details") {
                    TextField("Workout Name", text: $workoutName)
                    TextField("Description (optional)", text: $workoutDescription, axis: .vertical)
                        .lineLimit(2...4)
                    DatePicker("Scheduled For", selection: $scheduledDate, displayedComponents: [.date])
                }
                
                Section("Exercises") {
                    if exercises.isEmpty {
                        Text("No exercises added yet")
                            .foregroundStyle(.secondary)
                            .font(.callout)
                    } else {
                        ForEach(exercises) { exercise in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(exercise.name)
                                    .font(.headline)
                                HStack(spacing: 12) {
                                    Text("\(exercise.sets) × \(exercise.reps)")
                                    Text("Rest: \(exercise.rest)")
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                if !exercise.notes.isEmpty {
                                    Text(exercise.notes)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { indexSet in
                            exercises.remove(atOffsets: indexSet)
                        }
                        .onMove { from, to in
                            exercises.move(fromOffsets: from, toOffset: to)
                        }
                    }
                    
                    Button {
                        showingAddExercise = true
                    } label: {
                        Label("Add Exercise", systemImage: "plus.circle")
                    }
                }
            }
            .navigationTitle("Assign Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Assign") { assignWorkout() }
                        .disabled(workoutName.trimmingCharacters(in: .whitespaces).isEmpty || exercises.isEmpty)
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                AddExerciseView { exercise in
                    exercises.append(exercise)
                }
            }
        }
    }
    
    private func assignWorkout() {
        let assignment = WorkoutAssignment(
            clientId: client.id,
            workoutName: workoutName,
            workoutDescription: workoutDescription,
            scheduledDate: scheduledDate,
            status: "pending"
        )
        assignment.setExercises(exercises)
        context.insert(assignment)
        try? context.save()
        dismiss()
    }
}

// MARK: - Add Exercise View
struct AddExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (AssignmentExercise) -> Void
    
    @State private var name = ""
    @State private var sets = 3
    @State private var reps = "10"
    @State private var rest = "60s"
    @State private var notes = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("Exercise Name", text: $name)
                }
                
                Section("Sets & Reps") {
                    Stepper("Sets: \(sets)", value: $sets, in: 1...10)
                    TextField("Reps (e.g., 10 or 10-12)", text: $reps)
                    TextField("Rest (e.g., 60s or 2min)", text: $rest)
                }
                
                Section("Notes") {
                    TextField("Form cues, tempo, etc.", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { saveExercise() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
    
    private func saveExercise() {
        let exercise = AssignmentExercise(
            name: name,
            sets: sets,
            reps: reps,
            rest: rest,
            notes: notes
        )
        onSave(exercise)
        dismiss()
    }
}

// MARK: - Assignment Detail View
struct AssignmentDetailView: View {
    let assignment: WorkoutAssignment
    @Environment(\.modelContext) private var context
    @State private var trainerFeedback: String
    @State private var showingDeleteAlert = false
    
    init(assignment: WorkoutAssignment) {
        self.assignment = assignment
        _trainerFeedback = State(initialValue: assignment.trainerFeedback)
    }
    
    var statusColor: Color {
        switch assignment.status {
        case "completed": return .green
        case "in_progress": return .blue
        case "skipped": return .red
        default: return .orange
        }
    }
    
    var body: some View {
        List {
            Section("Workout Info") {
                LabeledContent("Status") {
                    Text(assignment.status.capitalized)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.2))
                        .foregroundStyle(statusColor)
                        .clipShape(Capsule())
                }
                
                LabeledContent("Scheduled", value: assignment.scheduledDate, format: .dateTime.day().month().year())
                
                if let completed = assignment.completedDate {
                    LabeledContent("Completed", value: completed, format: .dateTime.day().month().year())
                }
                
                if !assignment.workoutDescription.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Description")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(assignment.workoutDescription)
                    }
                }
            }
            
            Section("Exercises") {
                if assignment.exercises.isEmpty {
                    Text("No exercises")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(assignment.exercises) { exercise in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(exercise.name)
                                .font(.headline)
                            HStack(spacing: 16) {
                                Label("\(exercise.sets) sets", systemImage: "repeat")
                                Label(exercise.reps, systemImage: "number")
                                Label(exercise.rest, systemImage: "clock")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            
                            if !exercise.notes.isEmpty {
                                Text(exercise.notes)
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                                    .padding(.top, 4)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            
            if !assignment.clientNotes.isEmpty {
                Section("Client Notes") {
                    Text(assignment.clientNotes)
                }
            }
            
            Section("Trainer Feedback") {
                TextField("Add feedback for client...", text: $trainerFeedback, axis: .vertical)
                    .lineLimit(3...8)
                
                Button("Save Feedback") {
                    assignment.trainerFeedback = trainerFeedback
                    try? context.save()
                }
                .disabled(trainerFeedback == assignment.trainerFeedback)
            }
            
            Section {
                Button(role: .destructive) {
                    showingDeleteAlert = true
                } label: {
                    Label("Delete Assignment", systemImage: "trash")
                }
            }
        }
        .navigationTitle(assignment.workoutName)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Assignment?", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                context.delete(assignment)
                try? context.save()
            }
        }
    }
}

// MARK: - My Program View (For Clients)
struct MyProgramView: View {
    @Environment(\.modelContext) private var context
    @Query private var assignments: [WorkoutAssignment]
    
    // In a real app, you'd filter by current user's client ID
    // For now, showing all assignments as demo
    
    private var upcomingWorkouts: [WorkoutAssignment] {
        assignments
            .filter { $0.status == "pending" }
            .sorted { $0.scheduledDate < $1.scheduledDate }
    }
    
    private var completedWorkouts: [WorkoutAssignment] {
        assignments
            .filter { $0.status == "completed" }
            .sorted { ($0.completedDate ?? Date.distantPast) > ($1.completedDate ?? Date.distantPast) }
    }
    
    var body: some View {
        NavigationStack {
            List {
                if !upcomingWorkouts.isEmpty {
                    Section("This Week") {
                        ForEach(upcomingWorkouts) { assignment in
                            NavigationLink(destination: ClientWorkoutView(assignment: assignment)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(assignment.workoutName)
                                        .font(.headline)
                                    Text(assignment.scheduledDate, style: .date)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if !assignment.workoutDescription.isEmpty {
                                        Text(assignment.workoutDescription)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
                
                if !completedWorkouts.isEmpty {
                    Section("Completed") {
                        ForEach(completedWorkouts.prefix(5)) { assignment in
                            NavigationLink(destination: ClientWorkoutView(assignment: assignment)) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(assignment.workoutName)
                                            .font(.headline)
                                        if let completed = assignment.completedDate {
                                            Text(completed, style: .date)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                    }
                }
                
                if upcomingWorkouts.isEmpty && completedWorkouts.isEmpty {
                    ContentUnavailableView(
                        "No Workouts Assigned",
                        systemImage: "calendar.badge.clock",
                        description: Text("Your trainer hasn't assigned any workouts yet.")
                    )
                }
            }
            .navigationTitle("My Program")
        }
    }
}

// MARK: - Client Workout View
struct ClientWorkoutView: View {
    let assignment: WorkoutAssignment
    @Environment(\.modelContext) private var context
    @State private var clientNotes = ""
    @State private var showingCompleteAlert = false
    
    var body: some View {
        List {
            Section("Workout Details") {
                if !assignment.workoutDescription.isEmpty {
                    Text(assignment.workoutDescription)
                }
                LabeledContent("Scheduled", value: assignment.scheduledDate, format: .dateTime.day().month())
            }
            
            Section("Exercises") {
                ForEach(assignment.exercises) { exercise in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(exercise.name)
                            .font(.headline)
                        
                        HStack(spacing: 20) {
                            VStack(alignment: .leading) {
                                Text("Sets")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("\(exercise.sets)")
                                    .font(.title3.bold())
                            }
                            
                            VStack(alignment: .leading) {
                                Text("Reps")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(exercise.reps)
                                    .font(.title3.bold())
                            }
                            
                            VStack(alignment: .leading) {
                                Text("Rest")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(exercise.rest)
                                    .font(.title3.bold())
                            }
                        }
                        
                        if !exercise.notes.isEmpty {
                            Text(exercise.notes)
                                .font(.callout)
                                .foregroundStyle(.blue)
                                .padding(.top, 4)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            
            if assignment.status == "pending" {
                Section("Session Notes") {
                    TextField("How did it go? Any issues?", text: $clientNotes, axis: .vertical)
                        .lineLimit(3...8)
                }
                
                Section {
                    Button {
                        showingCompleteAlert = true
                    } label: {
                        Label("Mark as Complete", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            
            if !assignment.trainerFeedback.isEmpty {
                Section("Trainer Feedback") {
                    Text(assignment.trainerFeedback)
                }
            }
        }
        .navigationTitle(assignment.workoutName)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Complete Workout?", isPresented: $showingCompleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Complete") {
                completeWorkout()
            }
        } message: {
            Text("Mark this workout as completed?")
        }
    }
    
    private func completeWorkout() {
        assignment.status = "completed"
        assignment.completedDate = Date()
        assignment.clientNotes = clientNotes
        try? context.save()
    }
}

#Preview {
    MyProgramView()
        .modelContainer(for: [WorkoutAssignment.self])
}
