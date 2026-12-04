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
                .foregroundStyle(isEnabled ? DesignSystem.Colors.onAccent : DesignSystem.Colors.disabledText)
                .multilineTextAlignment(.center)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: DesignSystem.Metrics.buttonHeight)
        }
        .background(isEnabled ? DesignSystem.Colors.accentYellow : DesignSystem.Colors.disabledFill)
        .clipShape(Capsule())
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
                .multilineTextAlignment(.center)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: DesignSystem.Metrics.buttonHeight)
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
                .multilineTextAlignment(.center)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: DesignSystem.Metrics.buttonHeight)
        }
        .background(DesignSystem.Colors.dangerFill)
        .clipShape(Capsule())
    }
}
