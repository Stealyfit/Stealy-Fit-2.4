//
//  DashboardView.swift
//  Stealy Fit 2.4
//
//  Modern, colorful dashboard
//

import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Query private var workouts: [WorkoutRecord]
    @Query private var meals: [MealLogItem]
    @Query private var profiles: [UserProfile]
    @Query private var clients: [Client]
    @Query private var assignments: [WorkoutAssignment]

    private var weekStart: Date { sfStartOfWeek() }
    private var dayStart: Date { sfStartOfDay() }

    private var kmByDay: [(date: Date, km: Double)] {
        (0..<7).map { i in
            let d = Calendar.current.date(byAdding: .day, value: i, to: weekStart)!
            let n = Calendar.current.date(byAdding: .day, value: 1, to: d)!
            let km = workouts.filter { $0.date >= d && $0.date < n }.map { $0.distanceMeters/1000 }.reduce(0, +)
            return (d, km)
        }
    }
    
    private var weeklyKm: Double {
        workouts.filter { $0.date >= weekStart }.map { $0.distanceMeters/1000 }.reduce(0, +)
    }
    
    private var weeklyTime: Double {
        workouts.filter { $0.date >= weekStart }.map { $0.durationSec }.reduce(0, +)
    }
    
    private var bestPace: Double? {
        workouts.filter { $0.date >= weekStart }.compactMap { $0.avgPaceSecPerKm }.min()
    }
    
    private var workoutsThisWeek: Int {
        workouts.filter { $0.date >= weekStart }.count
    }

    private var todayMeals: [MealLogItem] {
        meals.filter { $0.date >= dayStart }
    }
    
    private var totals: (cal: Double, p: Double, c: Double, f: Double) {
        todayMeals.reduce((0,0,0,0)) { ($0.0+$1.calories, $0.1+$1.proteinG, $0.2+$1.carbsG, $0.3+$1.fatG) }
    }
    
    private var profile: UserProfile {
        profiles.first ?? { let p = UserProfile(); context.insert(p); try? context.save(); return p }()
    }
    
    private var pendingAssignments: Int {
        assignments.filter { $0.status == "pending" }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Welcome Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Welcome back! 👋")
                            .font(.title2.bold())
                            .foregroundStyle(SFTheme.textPrimary)
                        Text("Let's crush today's goals")
                            .font(.subheadline)
                            .foregroundStyle(SFTheme.textSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, SFTheme.pad)
                .padding(.top, 8)
                
                // Quick Stats Grid
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    GradientStatCard(
                        title: "Distance",
                        value: String(format: "%.1f", weeklyKm),
                        unit: "km",
                        icon: "figure.run",
                        gradient: SFTheme.blueGradient
                    )
                    
                    GradientStatCard(
                        title: "Workouts",
                        value: "\(workoutsThisWeek)",
                        unit: "this week",
                        icon: "flame.fill",
                        gradient: SFTheme.orangeGradient
                    )
                }
                .padding(.horizontal, SFTheme.pad)
                
                // Weekly Activity Chart
                ModernCard {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Weekly Activity")
                                    .font(.headline)
                                Text("\(workoutsThisWeek) workouts • \(String(format: "%.1f km", weeklyKm))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let pace = bestPace {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("Best Pace")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(sfFormatPace(pace))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(SFTheme.primaryGreen)
                                }
                            }
                        }
                        
                        Chart(kmByDay, id: \.date) { item in
                            BarMark(
                                x: .value("Day", item.date, unit: .day),
                                y: .value("Km", item.km)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [SFTheme.primaryBlue, SFTheme.primaryPurple],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .cornerRadius(6)
                        }
                        .frame(height: 160)
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .day)) { value in
                                if let date = value.as(Date.self) {
                                    AxisValueLabel {
                                        Text(date.formatted(.dateTime.weekday(.narrow)))
                                            .font(.caption2)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, SFTheme.pad)
                
                // Readiness Score
                ModernCard {
                    let score = sfReadinessScore(workouts: workouts)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "heart.circle.fill")
                                .foregroundStyle(scoreColor(score.score))
                                .font(.title2)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Readiness Score")
                                    .font(.headline)
                                Text(score.label)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            ZStack {
                                ColorfulProgressRing(
                                    progress: Double(score.score) / 100.0,
                                    color: scoreColor(score.score)
                                )
                                .frame(width: 50, height: 50)
                                
                                Text("\(score.score)")
                                    .font(.headline.bold())
                                    .foregroundStyle(scoreColor(score.score))
                            }
                        }
                        
                        Text("Based on your recent training load and recovery")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, SFTheme.pad)
                
                // Nutrition Overview
                ModernCard {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Today's Nutrition")
                                .font(.headline)
                            Spacer()
                            NavigationLink(destination: NutritionView()) {
                                Text("View Details")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(SFTheme.primaryBlue)
                            }
                        }
                        
                        if todayMeals.isEmpty {
                            HStack(spacing: 12) {
                                Image(systemName: "fork.knife.circle.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(SFTheme.primaryBlue.opacity(0.3))
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("No meals logged yet")
                                        .font(.subheadline.weight(.medium))
                                    Text("Track your nutrition in the Nutrition tab")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(SFTheme.primaryBlue.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            HStack(spacing: 12) {
                                MacroRing(
                                    title: "Calories",
                                    value: totals.cal,
                                    goal: profile.calorieGoal,
                                    unit: "",
                                    color: SFTheme.primaryBlue
                                )
                                
                                MacroRing(
                                    title: "Protein",
                                    value: totals.p,
                                    goal: profile.proteinGoalG,
                                    unit: "g",
                                    color: SFTheme.primaryGreen
                                )
                                
                                MacroRing(
                                    title: "Carbs",
                                    value: totals.c,
                                    goal: profile.carbsGoalG,
                                    unit: "g",
                                    color: SFTheme.accentOrange
                                )
                                
                                MacroRing(
                                    title: "Fat",
                                    value: totals.f,
                                    goal: profile.fatGoalG,
                                    unit: "g",
                                    color: SFTheme.accentPink
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, SFTheme.pad)
                
                // Client Overview (if you have clients)
                if !clients.isEmpty {
                    ModernCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "person.2.circle.fill")
                                    .foregroundStyle(SFTheme.primaryPurple)
                                    .font(.title2)
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Your Clients")
                                        .font(.headline)
                                    Text("\(clients.filter { $0.isActive }.count) active")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                
                                Spacer()
                                
                                if pendingAssignments > 0 {
                                    Badge(text: "\(pendingAssignments) pending", color: SFTheme.accentOrange)
                                }
                            }
                            
                            NavigationLink(destination: ClientsView()) {
                                HStack {
                                    Text("Manage Clients")
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                }
                                .foregroundStyle(SFTheme.primaryPurple)
                                .padding()
                                .background(SFTheme.primaryPurple.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .padding(.horizontal, SFTheme.pad)
                }
            }
            .padding(.vertical)
        }
        .background(SFTheme.backgroundLight.ignoresSafeArea())
        .navigationTitle("Home")
    }
    
    private func scoreColor(_ score: Int) -> Color {
        if score >= 80 { return SFTheme.primaryGreen }
        if score >= 60 { return SFTheme.primaryBlue }
        if score >= 40 { return SFTheme.accentOrange }
        return SFTheme.accentPink
    }
}

// MARK: - Macro Ring
struct MacroRing: View {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    let color: Color
    
    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(value / goal, 1.0)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                ColorfulProgressRing(progress: progress, color: color)
                    .frame(width: 50, height: 50)
                
                Text(String(format: "%.0f%%", progress * 100))
                    .font(.caption2.bold())
                    .foregroundStyle(color)
            }
            
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            
            Text(String(format: "%.0f\(unit)", value))
                .font(.caption.bold())
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .modelContainer(for: [WorkoutRecord.self, MealLogItem.self, UserProfile.self, Client.self, WorkoutAssignment.self])
}

