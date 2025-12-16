//
//  Logview.swift
//  Stealy Fit 2.4
//
//  Modern, colorful workout history
//

import SwiftUI
import SwiftData

struct LogView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutRecord.date, order: .reverse)
    private var workouts: [WorkoutRecord]

    @State private var filter: TimeFilter = .all
    @State private var searchText = ""

    enum TimeFilter: String, CaseIterable {
        case week = "This Week"
        case month = "This Month"
        case year = "This Year"
        case all = "All Time"
    }

    private var filteredWorkouts: [WorkoutRecord] {
        let now = Date()
        let filtered: [WorkoutRecord]

        switch filter {
        case .week:
            let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: now)!
            filtered = workouts.filter { $0.date >= weekAgo }
        case .month:
            let monthAgo = Calendar.current.date(byAdding: .month, value: -1, to: now)!
            filtered = workouts.filter { $0.date >= monthAgo }
        case .year:
            let yearAgo = Calendar.current.date(byAdding: .year, value: -1, to: now)!
            filtered = workouts.filter { $0.date >= yearAgo }
        case .all:
            filtered = workouts
        }

        if searchText.isEmpty {
            return filtered
        }

        return filtered.filter { workout in
            let dateString = workout.date.formatted(date: .long, time: .omitted)
            return dateString.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var totalStats: (distance: Double, time: Double, count: Int) {
        let total = filteredWorkouts.reduce((0.0, 0.0, 0)) { result, workout in
            (result.0 + workout.distanceMeters/1000, result.1 + workout.durationSec, result.2 + 1)
        }
        return total
    }

    // Group workouts by month
    private var groupedWorkouts: [(month: String, workouts: [WorkoutRecord])] {
        let grouped = Dictionary(grouping: filteredWorkouts) { workout in
            workout.date.formatted(.dateTime.year().month(.wide))
        }
        return grouped.map { (month: $0.key, workouts: $0.value) }
            .sorted { first, second in
                guard let firstDate = first.workouts.first?.date,
                      let secondDate = second.workouts.first?.date else { return false }
                return firstDate > secondDate
            }
    }

    private var contentView: some View {
        Group {
            if workouts.isEmpty {
                EmptyStateView(
                    icon: "figure.run.circle.fill",
                    title: "No Workouts Yet",
                    message: "Start your first GPS workout in the Train tab!",
                    actionLabel: "Start Training",
                    action: nil
                )
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        // Stats Summary
                        if !filteredWorkouts.isEmpty {
                            ModernCard {
                                VStack(spacing: 16) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("\(filter.rawValue)")
                                                .font(.headline)
                                            Text("\(totalStats.count) workouts")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }

                                    HStack(spacing: 12) {
                                        StatPill(
                                            value: String(format: "%.1f", totalStats.distance),
                                            unit: "km",
                                            label: "Distance",
                                            color: SFTheme.primaryBlue
                                        )

                                        StatPill(
                                            value: formatTotalTime(totalStats.time),
                                            unit: "",
                                            label: "Time",
                                            color: SFTheme.primaryGreen
                                        )

                                        if totalStats.distance > 0 && totalStats.time > 0 {
                                            let avgPace = totalStats.time / totalStats.distance
                                            StatPill(
                                                value: formatPace(avgPace),
                                                unit: "/km",
                                                label: "Avg Pace",
                                                color: SFTheme.accentOrange
                                            )
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, SFTheme.pad)
                        }

                        // Filter Picker
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(TimeFilter.allCases, id: \.self) { filterOption in
                                    FilterChip(
                                        title: filterOption.rawValue,
                                        isSelected: filter == filterOption
                                    ) {
                                        withAnimation(.spring(response: 0.3)) {
                                            filter = filterOption
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, SFTheme.pad)
                        }

                        // Workouts List
                        if filteredWorkouts.isEmpty {
                            ModernCard {
                                VStack(spacing: 12) {
                                    Image(systemName: "magnifyingglass.circle.fill")
                                        .font(.system(size: 50))
                                        .foregroundStyle(SFTheme.textSecondary.opacity(0.5))

                                    Text("No workouts in this period")
                                        .font(.subheadline.weight(.medium))

                                    Text("Try selecting a different time range")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 40)
                            }
                            .padding(.horizontal, SFTheme.pad)
                        } else {
                            ForEach(groupedWorkouts, id: \.month) { group in
                                WorkoutMonthSection(group: group)
                            }
                        }
                    }
                    .padding(.vertical)
                }
                .background(SFTheme.backgroundLight.ignoresSafeArea())
                .searchable(text: $searchText, prompt: "Search workouts...")
            }
        }
    }

    var body: some View {
        NavigationStack {
            contentView
                .navigationTitle("Activity Log")
        }
    }

    private func formatTotalTime(_ seconds: Double) -> String {
        let hours = Int(seconds) / 3600
        let mins = (Int(seconds) % 3600) / 60
        if hours > 0 {
            return String(format: "%dh %dm", hours, mins)
        }
        return String(format: "%dm", mins)
    }

    private func formatPace(_ secPerKm: Double) -> String {
        guard secPerKm > 0 && secPerKm < 3600 else { return "–:––" }
        let mins = Int(secPerKm) / 60
        let secs = Int(secPerKm) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

struct WorkoutMonthSection: View {
    let group: (month: String, workouts: [WorkoutRecord])

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(group.month)
                .font(.title3.bold())
                .foregroundStyle(SFTheme.textPrimary)
                .padding(.horizontal, SFTheme.pad)

            ForEach(group.workouts) { workout in
                NavigationLink(destination: WorkoutRecordDetailView(workout: workout)) {
                    WorkoutCard(workout: workout)
                        .padding(.horizontal, SFTheme.pad)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
}

struct WorkoutRecordDetailView: View {
    let workout: WorkoutRecord

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(workout.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.title2.bold())

                Text(String(format: "%.2f km", workout.distanceMeters/1000))
                    .font(.headline)

                Text("Duration: \(formatDuration(workout.durationSec))")
                    .font(.subheadline)

                if let pace = workout.avgPaceSecPerKm {
                    Text("Avg Pace: \(formatPace(pace))/km")
                        .font(.subheadline)
                }
            }
            .padding()
        }
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func formatDuration(_ seconds: Double) -> String {
        let s = Int(seconds)
        let h = s / 3600
        let m = (s % 3600) / 60
        if h > 0 { return String(format: "%dh %dm", h, m) }
        return String(format: "%dm", m)
    }

    private func formatPace(_ secPerKm: Double) -> String {
        let mins = Int(secPerKm) / 60
        let secs = Int(secPerKm) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Workout Card
struct WorkoutCard: View {
    let workout: WorkoutRecord

    private var workoutIcon: String {
        if workout.distanceMeters > 10000 {
            return "figure.run"
        } else if workout.distanceMeters > 5000 {
            return "figure.walk"
        } else {
            return "figure.cooldown"
        }
    }

    private var cardGradient: LinearGradient {
        let progress = min(workout.distanceMeters / 10000, 1.0)
        if progress > 0.7 {
            return SFTheme.greenGradient
        } else if progress > 0.4 {
            return SFTheme.blueGradient
        } else {
            return SFTheme.orangeGradient
        }
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon with gradient background
            ZStack {
                Circle()
                    .fill(cardGradient)
                    .frame(width: 56, height: 56)

                Image(systemName: workoutIcon)
                    .font(.title3)
                    .foregroundStyle(.white)
            }

            // Workout info
            VStack(alignment: .leading, spacing: 6) {
                Text(workout.date, style: .date)
                    .font(.headline)
                    .foregroundStyle(SFTheme.textPrimary)

                Text(workout.date, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 16) {
                    Label(
                        String(format: "%.2f km", workout.distanceMeters/1000),
                        systemImage: "arrow.forward"
                    )
                    .font(.caption)
                    .foregroundStyle(SFTheme.primaryBlue)

                    Label(
                        formatDuration(workout.durationSec),
                        systemImage: "clock"
                    )
                    .font(.caption)
                    .foregroundStyle(SFTheme.primaryGreen)

                    if let pace = workout.avgPaceSecPerKm {
                        Label(
                            formatPace(pace),
                            systemImage: "speedometer"
                        )
                        .font(.caption)
                        .foregroundStyle(SFTheme.accentOrange)
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }

    private func formatDuration(_ seconds: Double) -> String {
        let s = Int(seconds)
        let h = s / 3600
        let m = (s % 3600) / 60
        if h > 0 {
            return String(format: "%dh %dm", h, m)
        }
        return String(format: "%dm", m)
    }

    private func formatPace(_ secPerKm: Double) -> String {
        let mins = Int(secPerKm) / 60
        let secs = Int(secPerKm) % 60
        return String(format: "%d:%02d/km", mins, secs)
    }
}

// MARK: - Stat Pill
struct StatPill: View {
    let value: String
    let unit: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3.bold())
                    .monospacedDigit()
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(color)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
