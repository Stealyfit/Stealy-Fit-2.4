//
//  Theme.swift
//  Stealy Fit 2.4
//
//  Modern, colorful theme inspired by Everfit
//

import SwiftUI

struct SFTheme {
    // MARK: - Colors (Everfit-style)
    static let primaryBlue = Color(red: 0.29, green: 0.56, blue: 0.89) // #4A8FE3
    static let primaryPurple = Color(red: 0.58, green: 0.40, blue: 0.93) // #9466ED
    static let primaryGreen = Color(red: 0.30, green: 0.85, blue: 0.39) // #4DD964
    static let accentOrange = Color(red: 1.0, green: 0.58, blue: 0.0) // #FF9500
    static let accentPink = Color(red: 1.0, green: 0.27, blue: 0.48) // #FF457A
    
    // Background colors
    static let backgroundLight = Color(.systemGroupedBackground)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    
    // Gradient backgrounds
    static let bgGradient = LinearGradient(
        colors: [
            Color(.systemGroupedBackground),
            Color(.systemGroupedBackground)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
    
    static let blueGradient = LinearGradient(
        colors: [primaryBlue, primaryPurple],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let greenGradient = LinearGradient(
        colors: [primaryGreen, Color(red: 0.20, green: 0.75, blue: 0.29)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let orangeGradient = LinearGradient(
        colors: [accentOrange, Color(red: 1.0, green: 0.38, blue: 0.0)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    // MARK: - Spacing
    static let pad: CGFloat = 16
    static let cornerRadius: CGFloat = 16
    static let smallCornerRadius: CGFloat = 12
    
    // MARK: - Shadows
    static let cardShadow: some View = {
        EmptyView()
    }()
}

// MARK: - Modern Card Style
struct ModernCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 16
    var backgroundColor: Color = Color(.secondarySystemGroupedBackground)
    
    init(padding: CGFloat = 16, backgroundColor: Color = Color(.secondarySystemGroupedBackground), @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.backgroundColor = backgroundColor
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Stat Card with Gradient
struct GradientStatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let gradient: LinearGradient
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.white)
            
            VStack(spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.title2.bold())
                        .monospacedDigit()
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(gradient)
        .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
        .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Progress Ring (Colorful)
struct ColorfulProgressRing: View {
    let progress: Double // 0.0 to 1.0
    let color: Color
    let lineWidth: CGFloat = 8
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: lineWidth)
            
            Circle()
                .trim(from: 0, to: min(progress, 1.0))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: progress)
        }
    }
}

// MARK: - Action Button Style
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = SFTheme.primaryBlue
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
            .shadow(color: color.opacity(0.3), radius: 8, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Secondary Button Style
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(SFTheme.primaryBlue)
            .frame(maxWidth: .infinity)
            .padding()
            .background(SFTheme.primaryBlue.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: SFTheme.cornerRadius))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Badge View
struct Badge: View {
    let text: String
    let color: Color
    
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color)
            .clipShape(Capsule())
            .shadow(color: color.opacity(0.3), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Section Header
struct SectionHeaderView: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionLabel: String = "See All"
    
    var body: some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(SFTheme.textPrimary)
            
            Spacer()
            
            if let action = action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(SFTheme.primaryBlue)
                }
            }
        }
        .padding(.horizontal, SFTheme.pad)
        .padding(.top, 8)
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundStyle(SFTheme.primaryBlue.opacity(0.5))
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.title3.bold())
                    .foregroundStyle(SFTheme.textPrimary)
                
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(SFTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            if let actionLabel = actionLabel, let action = action {
                Button(action: action) {
                    Text(actionLabel)
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 40)
            }
        }
        .padding(40)
    }
}

// Legacy support (keep old components working)
struct Card<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    var body: some View {
        ModernCard { content }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct Ring: View {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    
    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(value / goal, 1.0)
    }
    
    var color: Color {
        progress >= 1.0 ? SFTheme.primaryGreen : SFTheme.primaryBlue
    }
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                ColorfulProgressRing(progress: progress, color: color)
                    .frame(width: 60, height: 60)
                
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
