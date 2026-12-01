import SwiftUI

/// Reused from Account Settings to change the parent PIN: verify the current one, then
/// enter a new one twice, same confirm pattern as SetPINView.
struct ChangePINView: View {
    var onComplete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var stage: Stage = .verifyCurrent
    @State private var newPIN = ""

    private enum Stage { case verifyCurrent, enterNew, confirmNew }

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

            switch stage {
            case .verifyCurrent:
                PINEntryView(verify: PINStore.verify, onSuccess: { stage = .enterNew })
                    .id("current")
            case .enterNew:
                PINEntryView(verify: { newPIN = $0; return true }, onSuccess: { stage = .confirmNew })
                    .id("new")
            case .confirmNew:
                PINEntryView(verify: { $0 == newPIN }, onSuccess: {
                    try? PINStore.set(newPIN)
                    onComplete()
                })
                .id("confirm")
            }

            Spacer()
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") { dismiss() }
            }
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
