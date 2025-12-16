import SwiftUI
import SwiftData

// MARK: - WORKOUT LIBRARY VIEW
struct WorkoutLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var savedWorkouts: [SavedWorkoutTemplate]
    @State private var showCreateWorkout = false
    @State private var searchText = ""
    @State private var selectedDifficulty: String = "All"
    @State private var selectedType: WorkoutType?
    
    let difficulties = ["All", "Beginner", "Intermediate", "Advanced"]
    
    var filteredWorkouts: [WorkoutTemplate] {
        var workouts = savedWorkouts.map { $0.toWorkoutTemplate() }
        
        if selectedDifficulty != "All" {
            workouts = workouts.filter { $0.difficulty == selectedDifficulty }
        }
        
        if let type = selectedType {
            workouts = workouts.filter { $0.workoutType == type }
        }
        
        if !searchText.isEmpty {
            workouts = workouts.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return workouts
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // FILTERS
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(difficulties, id: \.self) { difficulty in
                            FilterChip(
                                title: difficulty,
                                isSelected: selectedDifficulty == difficulty,
                                onTap: {
                                    selectedDifficulty = difficulty
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 12)
                
                // WORKOUT LIST
                if filteredWorkouts.isEmpty {
                    EmptyLibraryView(onCreateNew: {
                        showCreateWorkout = true
                    })
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(filteredWorkouts) { workout in
                                WorkoutTemplateCard(workout: workout)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Workout Library")
            .searchable(text: $searchText, prompt: "Search workouts...")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCreateWorkout = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showCreateWorkout) {
                WorkoutBuilderView()
            }
        }
    }
}

// MARK: - FILTER CHIP
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray6))
                .cornerRadius(20)
        }
    }
}

// MARK: - EMPTY LIBRARY VIEW
struct EmptyLibraryView: View {
    let onCreateNew: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "books.vertical")
                .font(.system(size: 80))
                .foregroundColor(.gray)
            
            Text("No Workouts Yet")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Create your first workout template to get started!")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button(action: onCreateNew) {
                Label("Create Workout", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(25)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - WORKOUT TEMPLATE CARD
struct WorkoutTemplateCard: View {
    let workout: WorkoutTemplate
    @State private var showDetails = false
    
    var body: some View {
        Button(action: { showDetails = true }) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: workout.workoutType.icon)
                        .font(.title2)
                        .foregroundColor(workout.workoutType.color)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text(workout.description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                }
                
                Divider()
                
                HStack(spacing: 16) {
                    Label("\(workout.estimatedDuration) min", systemImage: "clock")
                    Label(workout.difficulty, systemImage: "chart.bar")
                    Label("\(workout.sections.count) sections", systemImage: "list.bullet")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(16)
        }
        .sheet(isPresented: $showDetails) {
            WorkoutDetailView(workout: workout)
        }
    }
}

// MARK: - WORKOUT DETAIL VIEW
struct WorkoutDetailView: View {
    let workout: WorkoutTemplate
    @Environment(\.dismiss) private var dismiss
    @State private var showAssignSheet = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // HEADER
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: workout.workoutType.icon)
                                .font(.largeTitle)
                                .foregroundColor(workout.workoutType.color)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(workout.name)
                                    .font(.title)
                                    .fontWeight(.bold)
                                
                                Text(workout.workoutType.rawValue)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Text(workout.description)
                            .font(.body)
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 20) {
                            InfoBadge(icon: "clock", text: "\(workout.estimatedDuration) min")
                            InfoBadge(icon: "chart.bar", text: workout.difficulty)
                            InfoBadge(icon: "list.bullet", text: "\(workout.sections.count) sections")
                        }
                    }
                    .padding()
                    
                    // SECTIONS
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Workout Structure")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ForEach(workout.sections) { section in
                            SectionPreviewCard(section: section)
                        }
                    }
                }
                .padding(.top)
            }
            .navigationTitle("Workout Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { /* Start workout */ }) {
                            Label("Start Workout", systemImage: "play.fill")
                        }
                        
                        Button(action: { showAssignSheet = true }) {
                            Label("Assign to Client", systemImage: "person.badge.plus")
                        }
                        
                        Button(action: { /* Edit */ }) {
                            Label("Edit", systemImage: "pencil")
                        }
                        
                        Button(role: .destructive, action: { /* Delete */ }) {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
}

// MARK: - INFO BADGE
struct InfoBadge: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.caption)
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.blue)
        .cornerRadius(12)
    }
}

// MARK: - SECTION PREVIEW CARD
struct SectionPreviewCard: View {
    let section: WorkoutSection
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
            
            ForEach(section.exercises) { exercise in
                HStack {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 6))
                        .foregroundColor(.blue)
                    
                    Text(exercise.name)
                        .font(.subheadline)
                    
                    Spacer()
                    
                    Text("\(exercise.sets) × \(exercise.reps)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

// MARK: - WORKOUT BUILDER VIEW
struct WorkoutBuilderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var workoutName = ""
    @State private var workoutDescription = ""
    @State private var selectedType: WorkoutType = .weightTraining
    @State private var difficulty: String = "Intermediate"
    @State private var estimatedDuration: Int = 45
    @State private var sections: [WorkoutSection] = []
    @State private var showAddSection = false
    
    let difficulties = ["Beginner", "Intermediate", "Advanced"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Info") {
                    TextField("Workout Name", text: $workoutName)
                    
                    TextField("Description", text: $workoutDescription, axis: .vertical)
                        .lineLimit(3...6)
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(WorkoutType.allCases, id: \.self) { type in
                            HStack {
                                Image(systemName: type.icon)
                                Text(type.rawValue)
                            }
                            .tag(type)
                        }
                    }
                    
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(difficulties, id: \.self) { diff in
                            Text(diff).tag(diff)
                        }
                    }
                    
                    Stepper("Duration: \(estimatedDuration) min", value: $estimatedDuration, in: 10...180, step: 5)
                }
                
                Section("Sections") {
                    if sections.isEmpty {
                        Text("No sections added yet")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(sections) { section in
                            SectionRow(section: section)
                        }
                        .onDelete(perform: deleteSections)
                        .onMove(perform: moveSections)
                    }
                    
                    Button(action: { showAddSection = true }) {
                        Label("Add Section", systemImage: "plus.circle.fill")
                    }
                }
            }
            .navigationTitle("Create Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveWorkout()
                    }
                    .disabled(workoutName.isEmpty || sections.isEmpty)
                }
            }
            .sheet(isPresented: $showAddSection) {
                AddSectionView(onAdd: { newSection in
                    sections.append(newSection)
                })
            }
        }
    }
    
    private func saveWorkout() {
        let template = WorkoutTemplate(
            name: workoutName,
            description: workoutDescription,
            workoutType: selectedType,
            sections: sections,
            estimatedDuration: estimatedDuration,
            difficulty: difficulty
        )
        
        let savedTemplate = SavedWorkoutTemplate(from: template)
        modelContext.insert(savedTemplate)
        dismiss()
    }
    
    private func deleteSections(at offsets: IndexSet) {
        sections.remove(atOffsets: offsets)
    }
    
    private func moveSections(from source: IndexSet, to destination: Int) {
        sections.move(fromOffsets: source, toOffset: destination)
    }
}

// MARK: - SECTION ROW
struct SectionRow: View {
    let section: WorkoutSection
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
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
            
            Text("\(section.exercises.count) exercises")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - ADD SECTION VIEW
struct AddSectionView: View {
    @Environment(\.dismiss) private var dismiss
    let onAdd: (WorkoutSection) -> Void
    
    @State private var sectionName = ""
    @State private var sectionType: WorkoutSectionType = .regular
    @State private var exercises: [Exercise] = []
    @State private var showAddExercise = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Section Info") {
                    TextField("Section Name", text: $sectionName)
                    
                    Picker("Type", selection: $sectionType) {
                        ForEach([WorkoutSectionType.regular, .interval, .amrap, .superset], id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                }
                
                Section("Exercises") {
                    if exercises.isEmpty {
                        Text("No exercises added")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(exercises) { exercise in
                            ExerciseRow(exercise: exercise)
                        }
                        .onDelete(perform: deleteExercises)
                    }
                    
                    Button(action: { showAddExercise = true }) {
                        Label("Add Exercise", systemImage: "plus.circle.fill")
                    }
                }
            }
            .navigationTitle("Add Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let section = WorkoutSection(
                            name: sectionName,
                            type: sectionType,
                            exercises: exercises
                        )
                        onAdd(section)
                        dismiss()
                    }
                    .disabled(sectionName.isEmpty || exercises.isEmpty)
                }
            }
            .sheet(isPresented: $showAddExercise) {
                AddExerciseSheetView(onSave: { newExercise in
                    exercises.append(newExercise)
                })
            }
        }
    }
    
    private func deleteExercises(at offsets: IndexSet) {
        exercises.remove(atOffsets: offsets)
    }
}

// MARK: - EXERCISE ROW
struct ExerciseRow: View {
    let exercise: Exercise
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(exercise.name)
                .font(.subheadline)
                .fontWeight(.medium)
            
            let details = "\(exercise.sets) sets × \(exercise.reps) reps @ \(exercise.weight)"
            Text(details)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - ADD EXERCISE VIEW
struct AddExerciseSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Exercise) -> Void
    
    @State private var exerciseName = ""
    @State private var sets = 3
    @State private var reps = "12"
    @State private var weight = "BW"
    @State private var restTime = 60
    @State private var notes = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise Details") {
                    TextField("Exercise Name", text: $exerciseName)
                        .autocapitalization(.words)
                    
                    Stepper("Sets: \(sets)", value: $sets, in: 1...10)
                    
                    TextField("Reps", text: $reps)
                        .keyboardType(.numbersAndPunctuation)
                    
                    TextField("Weight (e.g., 135 lbs or BW)", text: $weight)
                    
                    Stepper("Rest: \(restTime)s", value: $restTime, in: 0...300, step: 15)
                }
                
                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let exercise = Exercise(
                            name: exerciseName,
                            sets: sets,
                            reps: reps,
                            weight: weight,
                            restTime: restTime,
                            notes: notes
                        )
                        onSave(exercise)
                        dismiss()
                    }
                    .disabled(exerciseName.isEmpty)
                }
            }
        }
    }
}
