//
//  ContentView.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true
    @State private var showingOnboarding = false
    
    var body: some View {
        TabView {
            NavigationStack { DashboardView() }
                .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack { Trainview() }
                .tabItem { Label("Train", systemImage: "figure.run") }

            NavigationStack { LogView() }
                .tabItem { Label("Log", systemImage: "list.bullet.rectangle.fill") }

            NavigationStack { NutritionView() }
                .tabItem { Label("Nutrition", systemImage: "fork.knife") }
            
            NavigationStack { Clientsview() }
                .tabItem { Label("Clients", systemImage: "person.2.fill") }
            
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .background(SFTheme.bgGradient.ignoresSafeArea())
        .onAppear {
            if !hasCompletedOnboarding {
                showingOnboarding = true
            }
        }
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
        }
    }
}

#Preview { ContentView() }
