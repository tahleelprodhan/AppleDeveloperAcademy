import SwiftUI

/// The yellow pill button used for main actions (Next, Create, Approve…).
struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(DesignSystem.Colors.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: DesignSystem.Metrics.buttonHeight)
        }
        .background(DesignSystem.Colors.accentYellow)
        .clipShape(Capsule())
        .opacity(isEnabled ? 1 : 0.4)
        .disabled(!isEnabled)
        .accessibilityAddTraits(.isButton)
    }
}

/// Red outlined button for destructive choices (Reject).
struct DestructiveButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(DesignSystem.Colors.dangerRed)
                .frame(maxWidth: .infinity)
                .frame(height: DesignSystem.Metrics.buttonHeight)
        }
        .overlay(
            Capsule().stroke(DesignSystem.Colors.dangerRed, lineWidth: 2)
        )
    }
}

/// Solid red button used inside the reject sheet ("Reject chore").
struct DestructiveFilledButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: DesignSystem.Metrics.buttonHeight)
        }
        .background(DesignSystem.Colors.dangerRed)
        .clipShape(Capsule())
    }
}
