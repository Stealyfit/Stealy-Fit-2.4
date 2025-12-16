//
//  SettingsView.swift
//  Stealy Fit 2.4
//
//  Settings, profile, and app info
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    
    @State private var showingEditProfile = false
    @State private var showingEditGoals = false
    @State private var showingPrivacyPolicy = false
    @State private var showingAbout = false
    
    private var profile: UserProfile {
        profiles.first ?? {
            let p = UserProfile()
            context.insert(p)
            try? context.save()
            return p
        }()
    }
    
    var body: some View {
        NavigationStack {
            List {
                // Profile Section
                Section {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(SFTheme.blueGradient)
                                .frame(width: 70, height: 70)
                            
                            Text(profile.name.prefix(1).uppercased())
                                .font(.title.bold())
                                .foregroundStyle(.white)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.name)
                                .font(.title3.bold())
                            Text("Tap to edit profile")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        showingEditProfile = true
                    }
                }
                
                // Goals Section
                Section("Nutrition Goals") {
                    GoalRow(
                        icon: "flame.fill",
                        title: "Calories",
                        value: String(format: "%.0f", profile.calorieGoal),
                        color: SFTheme.primaryBlue
                    )
                    
                    GoalRow(
                        icon: "fork.knife",
                        title: "Protein",
                        value: String(format: "%.0fg", profile.proteinGoalG),
                        color: SFTheme.primaryGreen
                    )
                    
                    GoalRow(
                        icon: "leaf.fill",
                        title: "Carbs",
                        value: String(format: "%.0fg", profile.carbsGoalG),
                        color: SFTheme.accentOrange
                    )
                    
                    GoalRow(
                        icon: "drop.fill",
                        title: "Fat",
                        value: String(format: "%.0fg", profile.fatGoalG),
                        color: SFTheme.accentPink
                    )
                    
                    Button {
                        showingEditGoals = true
                    } label: {
                        HStack {
                            Image(systemName: "pencil.circle.fill")
                            Text("Edit Goals")
                        }
                        .foregroundStyle(SFTheme.primaryBlue)
                    }
                }
                
                // App Info Section
                Section("App Information") {
                    NavigationLink(destination: AboutView()) {
                        Label("About StealyFit", systemImage: "info.circle")
                    }
                    
                    Button {
                        showingPrivacyPolicy = true
                    } label: {
                        Label("Privacy Policy", systemImage: "hand.raised.fill")
                    }
                    .foregroundStyle(SFTheme.textPrimary)
                    
                    HStack {
                        Label("Version", systemImage: "app.badge")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                }
                
                // Permissions Section
                Section("Permissions") {
                    NavigationLink(destination: PermissionsView()) {
                        Label("Manage Permissions", systemImage: "lock.shield")
                    }
                }
                
                // Data Section
                Section("Data") {
                    Button(role: .destructive) {
                        // Clear data logic here
                    } label: {
                        Label("Clear All Data", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingEditProfile) {
                EditProfileView(profile: profile)
            }
            .sheet(isPresented: $showingEditGoals) {
                EditNutritionGoalsView(profile: profile)
            }
            .sheet(isPresented: $showingPrivacyPolicy) {
                PrivacyPolicyView()
            }
        }
    }
}

// MARK: - Goal Row
struct GoalRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}

// MARK: - Edit Profile View
struct EditProfileView: View {
    let profile: UserProfile
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String
    
    init(profile: UserProfile) {
        self.profile = profile
        _name = State(initialValue: profile.name)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("Name", text: $name)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        profile.name = name
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - About View
struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // App Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(SFTheme.blueGradient)
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "figure.run")
                        .font(.system(size: 60))
                        .foregroundStyle(.white)
                }
                .padding(.top, 40)
                
                VStack(spacing: 8) {
                    Text("StealyFit")
                        .font(.title.bold())
                    Text("Version 1.0.0")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                ModernCard {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("About")
                            .font(.headline)
                        
                        Text("StealyFit is your all-in-one fitness companion. Track workouts with GPS, manage nutrition, and coach clients - all in one beautiful app.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal)
                
                ModernCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Features")
                            .font(.headline)
                        
                        FeatureRow(icon: "location.fill", title: "GPS Workout Tracking", color: SFTheme.primaryBlue)
                        FeatureRow(icon: "fork.knife", title: "Nutrition Logging", color: SFTheme.primaryGreen)
                        FeatureRow(icon: "person.2.fill", title: "Client Management", color: SFTheme.primaryPurple)
                        FeatureRow(icon: "chart.line.uptrend.xyaxis", title: "Progress Analytics", color: SFTheme.accentOrange)
                    }
                }
                .padding(.horizontal)
                
                ModernCard {
                    VStack(spacing: 12) {
                        Text("Made with ❤️ by Auston Stealy")
                            .font(.subheadline)
                        
                        Text("© 2025 StealyFit. All rights reserved.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(SFTheme.backgroundLight.ignoresSafeArea())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)
            Text(title)
                .font(.subheadline)
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(SFTheme.primaryGreen)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Privacy Policy View
struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Privacy Policy")
                        .font(.title.bold())
                    
                    Text("Last updated: December 2024")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Group {
                        SectionText(title: "Data Collection", content: "StealyFit collects and stores your workout data, nutrition logs, and health information locally on your device. We use HealthKit to access your heart rate and distance data with your explicit permission.")
                        
                        SectionText(title: "Location Data", content: "GPS location data is used to track your workout routes. This data is stored locally on your device and is never shared with third parties without your consent.")
                        
                        SectionText(title: "Health Data", content: "Heart rate and other health metrics from HealthKit are used to provide accurate workout tracking and insights. This data remains private and is stored securely on your device.")
                        
                        SectionText(title: "Camera Access", content: "Camera access is used solely for scanning food barcodes to log nutritional information. No photos are stored or transmitted.")
                        
                        SectionText(title: "Data Security", content: "All your data is stored locally on your device using Apple's secure storage mechanisms. We do not transmit your personal data to external servers.")
                        
                        SectionText(title: "Your Rights", content: "You can delete all your data at any time through the Settings page. You can also revoke permissions for HealthKit, Location, and Camera access in your device Settings.")
                    }
                }
                .padding()
            }
            .background(SFTheme.backgroundLight.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct SectionText: View {
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(content)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Permissions View
struct PermissionsView: View {
    var body: some View {
        List {
            Section {
                PermissionRow(
                    icon: "heart.fill",
                    title: "HealthKit",
                    description: "Heart rate and distance tracking",
                    color: SFTheme.accentPink
                )
                
                PermissionRow(
                    icon: "location.fill",
                    title: "Location",
                    description: "GPS workout tracking",
                    color: SFTheme.primaryBlue
                )
                
                PermissionRow(
                    icon: "camera.fill",
                    title: "Camera",
                    description: "Barcode scanning for nutrition",
                    color: SFTheme.primaryGreen
                )
            }
            
            Section {
                Text("To change permissions, go to Settings > StealyFit")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack {
                        Image(systemName: "gear")
                        Text("Open Settings")
                    }
                }
            }
        }
        .navigationTitle("Permissions")
    }
}

struct PermissionRow: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .foregroundStyle(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [UserProfile.self])
}

