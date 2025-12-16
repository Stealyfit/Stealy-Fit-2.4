//
//  NutritionView.swift
//  Stealy Fit 2.4
//
//  Modern, colorful nutrition tracking
//

import SwiftUI
import SwiftData

struct NutritionView: View {
    @Environment(\.modelContext) private var context
    @Query private var meals: [MealLogItem]
    @Query private var profiles: [UserProfile]

    @State private var showingAdd = false
    @State private var showingEditGoals = false

    private var today: Date { sfStartOfDay() }
    private var todayMeals: [MealLogItem] {
        meals.filter { $0.date >= today }
    }
    
    private var totals: (cal: Double, p: Double, c: Double, f: Double) {
        todayMeals.reduce((0,0,0,0)) {
            ($0.0+$1.calories, $0.1+$1.proteinG, $0.2+$1.carbsG, $0.3+$1.fatG)
        }
    }
    
    private var profile: UserProfile {
        profiles.first ?? {
            let p = UserProfile()
            context.insert(p)
            try? context.save()
            return p
        }()
    }
    
    private var caloriesRemaining: Double {
        profile.calorieGoal - totals.cal
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Calorie Summary Card
                    ModernCard {
                        VStack(spacing: 20) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Today's Calories")
                                        .font(.headline)
                                    Text("\(todayMeals.count) meals logged")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    showingEditGoals = true
                                } label: {
                                    Image(systemName: "gearshape.fill")
                                        .foregroundStyle(SFTheme.primaryBlue)
                                }
                            }
                            
                            // Big Calorie Display
                            VStack(spacing: 8) {
                                ZStack {
                                    ColorfulProgressRing(
                                        progress: min(totals.cal / profile.calorieGoal, 1.0),
                                        color: totals.cal > profile.calorieGoal ? SFTheme.accentOrange : SFTheme.primaryGreen
                                    )                                    .frame(width: 140, height: 140)
                                    
                                    VStack(spacing: 2) {
                                        Text(String(format: "%.0f", totals.cal))
                                            .font(.system(size: 36, weight: .bold))
                                            .monospacedDigit()
                                        Text("of \(String(format: "%.0f", profile.calorieGoal))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                
                                HStack(spacing: 4) {
                                    Image(systemName: caloriesRemaining >= 0 ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                        .foregroundStyle(caloriesRemaining >= 0 ? SFTheme.primaryGreen : SFTheme.accentOrange)
                                    Text(String(format: "%.0f cal %@", abs(caloriesRemaining), caloriesRemaining >= 0 ? "remaining" : "over"))
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(caloriesRemaining >= 0 ? SFTheme.primaryGreen : SFTheme.accentOrange)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, SFTheme.pad)
                    
                    // Macros Grid
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        MacroCard(
                            title: "Protein",
                            value: totals.p,
                            goal: profile.proteinGoalG,
                            unit: "g",
                            color: SFTheme.primaryBlue,
                            icon: "flame.fill"
                        )
                        
                        MacroCard(
                            title: "Carbs",
                            value: totals.c,
                            goal: profile.carbsGoalG,
                            unit: "g",
                            color: SFTheme.accentOrange,
                            icon: "leaf.fill"
                        )
                        
                        MacroCard(
                            title: "Fat",
                            value: totals.f,
                            goal: profile.fatGoalG,
                            unit: "g",
                            color: SFTheme.accentPink,
                            icon: "drop.fill"
                        )
                    }
                    .padding(.horizontal, SFTheme.pad)
                    
                    // Today's Meals
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Today's Meals")
                                .font(.title3.bold())
                            Spacer()
                            Button {
                                showingAdd = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add Meal")
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(SFTheme.primaryGreen)
                            }
                        }
                        .padding(.horizontal, SFTheme.pad)
                        
                        if todayMeals.isEmpty {
                            ModernCard {
                                VStack(spacing: 16) {
                                    Image(systemName: "fork.knife.circle.fill")
                                        .font(.system(size: 60))
                                        .foregroundStyle(SFTheme.primaryBlue.opacity(0.3))
                                    
                                    VStack(spacing: 8) {
                                        Text("No meals logged yet")
                                            .font(.headline)
                                        Text("Track your first meal to start hitting your nutrition goals")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .multilineTextAlignment(.center)
                                    }
                                    
                                    Button {
                                        showingAdd = true
                                    } label: {
                                        HStack {
                                            Image(systemName: "plus")
                                            Text("Add Meal")
                                        }
                                    }
                                    .buttonStyle(PrimaryButtonStyle())
                                    .padding(.horizontal, 40)
                                }
                                .padding(.vertical, 20)
                            }
                            .padding(.horizontal, SFTheme.pad)
                        } else {
                            ForEach(todayMeals.sorted(by: { $0.date > $1.date })) { meal in
                                MealCard(meal: meal) {
                                    context.delete(meal)
                                    try? context.save()
                                }
                                .padding(.horizontal, SFTheme.pad)
                            }
                        }
                    }
                }
                .padding(.vertical)
            }
            .background(SFTheme.backgroundLight.ignoresSafeArea())
            .navigationTitle("Nutrition")
            .sheet(isPresented: $showingAdd) {
                AddMealView()
            }
            .sheet(isPresented: $showingEditGoals) {
                EditNutritionGoalsView(profile: profile)
            }
        }
    }
}

// MARK: - Macro Card
struct MacroCard: View {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    let color: Color
    let icon: String
    
    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(value / goal, 1.0)
    }
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            ZStack {
                ColorfulProgressRing(
                    progress: progress,
                    color: color
                )                .frame(width: 60, height: 60)
                
                VStack(spacing: 0) {
                    Text(String(format: "%.0f", value))
                        .font(.subheadline.bold())
                        .monospacedDigit()
                    Text(unit)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            Text("\(String(format: "%.0f", goal))g goal")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Meal Card
struct MealCard: View {
    let meal: MealLogItem
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [SFTheme.primaryGreen, SFTheme.primaryGreen.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                
                Image(systemName: "fork.knife")
                    .foregroundStyle(.white)
            }
            
            // Meal info
            VStack(alignment: .leading, spacing: 6) {
                Text(meal.name)
                    .font(.headline)
                    .foregroundStyle(SFTheme.textPrimary)
                
                Text(meal.date, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                HStack(spacing: 12) {
                    MacroLabel(value: meal.calories, unit: "cal", color: SFTheme.primaryBlue)
                    MacroLabel(value: meal.proteinG, unit: "P", color: SFTheme.primaryGreen)
                    MacroLabel(value: meal.carbsG, unit: "C", color: SFTheme.accentOrange)
                    MacroLabel(value: meal.fatG, unit: "F", color: SFTheme.accentPink)
                }
            }
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundStyle(SFTheme.accentPink)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Macro Label
struct MacroLabel: View {
    let value: Double
    let unit: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 2) {
            Text(String(format: "%.0f", value))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
            Text(unit)
                .font(.caption2)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
    }
}

// MARK: - Add Meal View
struct AddMealView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    
    @State private var name = ""
    @State private var caloriesStr = ""
    @State private var proteinStr = ""
    @State private var carbsStr = ""
    @State private var fatStr = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ModernCard {
                        VStack(spacing: 16) {
                            HStack {
                                Image(systemName: "fork.knife.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(SFTheme.primaryGreen)
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Add Meal")
                                        .font(.headline)
                                    Text("Track your nutrition")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            
                            TextField("Meal name (e.g., Chicken & Rice)", text: $name)
                                .padding()
                                .background(Color(.tertiarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    
                    ModernCard {
                        VStack(spacing: 16) {
                            Text("Calories")
                                .font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            TextField("Calories", text: $caloriesStr)
                                .keyboardType(.numberPad)
                                .padding()
                                .background(Color(.tertiarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    
                    ModernCard {
                        VStack(spacing: 16) {
                            Text("Macros")
                                .font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            HStack(spacing: 12) {
                                VStack(spacing: 8) {
                                    Text("Protein")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("0", text: $proteinStr)
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.center)
                                        .padding()
                                        .background(SFTheme.primaryBlue.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                
                                VStack(spacing: 8) {
                                    Text("Carbs")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("0", text: $carbsStr)
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.center)
                                        .padding()
                                        .background(SFTheme.accentOrange.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                
                                VStack(spacing: 8) {
                                    Text("Fat")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("0", text: $fatStr)
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.center)
                                        .padding()
                                        .background(SFTheme.accentPink.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                            
                            Button {
                                autoCalcCalories()
                            } label: {
                                HStack {
                                    Image(systemName: "function")
                                    Text("Auto-calc Calories from Macros")
                                }
                                .font(.subheadline.weight(.medium))
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                    }
                }
                .padding()
            }
            .background(SFTheme.backgroundLight.ignoresSafeArea())
            .navigationTitle("Add Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
    
    private func autoCalcCalories() {
        let p = Double(proteinStr) ?? 0
        let c = Double(carbsStr) ?? 0
        let f = Double(fatStr) ?? 0
        caloriesStr = String(format: "%.0f", 4*(p+c) + 9*f)
    }

    private func save() {
        let meal = MealLogItem(
            name: name.isEmpty ? "Meal" : name,
            calories: Double(caloriesStr) ?? 0,
            proteinG: Double(proteinStr) ?? 0,
            carbsG: Double(carbsStr) ?? 0,
            fatG: Double(fatStr) ?? 0
        )
        context.insert(meal)
        try? context.save()
        dismiss()
    }
}

// MARK: - Edit Nutrition Goals
struct EditNutritionGoalsView: View {
    let profile: UserProfile
    @Environment(\.dismiss) private var dismiss
    
    @State private var calorieGoal: Double
    @State private var proteinGoal: Double
    @State private var carbsGoal: Double
    @State private var fatGoal: Double
    
    init(profile: UserProfile) {
        self.profile = profile
        _calorieGoal = State(initialValue: profile.calorieGoal)
        _proteinGoal = State(initialValue: profile.proteinGoalG)
        _carbsGoal = State(initialValue: profile.carbsGoalG)
        _fatGoal = State(initialValue: profile.fatGoalG)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Daily Calories")
                        Spacer()
                        TextField("Goal", value: $calorieGoal, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("Macros (grams)") {
                    HStack {
                        Text("Protein")
                        Spacer()
                        TextField("Goal", value: $proteinGoal, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("Carbs")
                        Spacer()
                        TextField("Goal", value: $carbsGoal, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                        Text("Fat")
                        Spacer()
                        TextField("Goal", value: $fatGoal, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .navigationTitle("Edit Goals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        profile.calorieGoal = calorieGoal
                        profile.proteinGoalG = proteinGoal
                        profile.carbsGoalG = carbsGoal
                        profile.fatGoalG = fatGoal
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        NutritionView()
    }
    .modelContainer(for: [MealLogItem.self, UserProfile.self])
}
