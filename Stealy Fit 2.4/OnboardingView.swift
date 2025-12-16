//
//  OnboardingView.swift
//  Stealy Fit 2.4
//
//  Beautiful onboarding experience
//

import SwiftUI

struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0
    
    let pages = [
        OnboardingPage(
            icon: "figure.run",
            title: "Track Your Workouts",
            description: "Record runs, bikes, and walks with live GPS tracking. See your route, pace, and stats in real-time.",
            color: SFTheme.primaryBlue
        ),
        OnboardingPage(
            icon: "fork.knife",
            title: "Log Your Nutrition",
            description: "Track calories and macros to hit your goals. Scan barcodes or add foods manually.",
            color: SFTheme.primaryGreen
        ),
        OnboardingPage(
            icon: "person.2.fill",
            title: "Coach Your Clients",
            description: "Create workout plans, assign them to clients, and track their progress all in one place.",
            color: SFTheme.primaryPurple
        ),
        OnboardingPage(
            icon: "chart.line.uptrend.xyaxis",
            title: "See Your Progress",
            description: "Beautiful analytics show your fitness journey. Watch your stats improve over time.",
            color: SFTheme.accentOrange
        )
    ]
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [pages[currentPage].color.opacity(0.1), SFTheme.backgroundLight],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    if currentPage < pages.count - 1 {
                        Button(action: {
                            hasCompletedOnboarding = true
                        }) {
                            Text("Skip")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding()
                        }
                    }
                }
                
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(page: pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Capsule()
                            .fill(currentPage == index ? pages[currentPage].color : Color.gray.opacity(0.3))
                            .frame(width: currentPage == index ? 24 : 8, height: 8)
                            .animation(.spring(response: 0.3), value: currentPage)
                    }
                }
                .padding(.bottom, 20)
                
                // FIXED BUTTON - buttonStyle instead of label closure
                Button(action: {
                    if currentPage < pages.count - 1 {
                        withAnimation {
                            currentPage += 1
                        }
                    } else {
                        hasCompletedOnboarding = true
                    }
                }) {
                    HStack {
                        Text(currentPage < pages.count - 1 ? "Next" : "Get Started")
                            .font(.headline)
                        Image(systemName: "arrow.right")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .foregroundStyle(.white)
                }
                .background(pages[currentPage].color)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: pages[currentPage].color.opacity(0.3), radius: 8, x: 0, y: 4)
                .padding(.horizontal, 32)
                .padding(.bottom, 40)
            }
        }
    }
}

struct OnboardingPage {
    let icon: String
    let title: String
    let description: String
    let color: Color
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [page.color, page.color.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 140, height: 140)
                    .shadow(color: page.color.opacity(0.3), radius: 20, x: 0, y: 10)
                
                Image(systemName: page.icon)
                    .font(.system(size: 60))
                    .foregroundStyle(.white)
            }
            
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 32, weight: .bold))
                    .multilineTextAlignment(.center)
                
                Text(page.description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    OnboardingView(hasCompletedOnboarding: .constant(false))
}
