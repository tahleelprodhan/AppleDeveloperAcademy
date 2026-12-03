import SwiftUI

/// Reused from Account Settings to change the parent PIN: verify the current one, then
/// enter a new one twice, same confirm pattern as SetPINView.
struct ChangePINView: View {
    var onComplete: () -> Void

    @State private var stage: Stage = .verifyCurrent
    @State private var newPIN = ""

    private enum Stage: Int { case verifyCurrent, enterNew, confirmNew }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            VStack(spacing: 8) {
                Text(title)
                    .font(DesignSystem.Typography.headline(24))
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            .contentTransition(.opacity)
            .animation(.easeInOut(duration: 0.2), value: stage)

            PINEntryView(verify: verify, onSuccess: advance, resetKey: stage.rawValue)

            Spacer()
            Spacer()
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationTitle("Change PIN")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func verify(_ pin: String) -> Bool {
        switch stage {
        case .verifyCurrent: return PINStore.verify(pin)
        case .enterNew: newPIN = pin; return true
        case .confirmNew: return pin == newPIN
        }
    }

    private func advance() {
        switch stage {
        case .verifyCurrent: stage = .enterNew
        case .enterNew: stage = .confirmNew
        case .confirmNew:
            try? PINStore.set(newPIN)
            onComplete()
        }
    }

    private var title: String {
        switch stage {
        case .verifyCurrent: "Enter your current PIN"
        case .enterNew: "Choose a new PIN"
        case .confirmNew: "Confirm your new PIN"
        }
    }

    private var subtitle: String {
        switch stage {
        case .verifyCurrent: "Verify it's you before changing it."
        case .enterNew: "Pick 4 digits only you know."
        case .confirmNew: "Enter it again to confirm."
        }
    }
}

#Preview {
    NavigationStack { ChangePINView(onComplete: {}) }
}
