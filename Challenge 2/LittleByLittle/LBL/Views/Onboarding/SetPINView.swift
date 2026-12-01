import SwiftUI

/// Screen 02. Asks for the PIN twice to confirm, reusing PINEntryView for both entries so
/// the mismatch case gets the same shake/clear treatment as every other wrong-PIN moment.
/// Per the PIN behavior spec (which wins over the mockup for behavior), entry auto-submits
/// on the 4th digit; "Complete Set Up" is shown to match the mockup but the flow advances
/// automatically once the confirmation matches.
struct SetPINView: View {
    var onComplete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var stage: Stage = .enter
    @State private var firstPIN = ""

    private enum Stage { case enter, confirm }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Button("Close") { dismiss() }
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.primaryBlue)

            Spacer()

            VStack(spacing: 10) {
                Text("Set a PIN to\nmanage your account")
                    .font(DesignSystem.Typography.headline())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text(stage == .enter
                     ? "Parents use this PIN to approve chores."
                     : "Enter it again to confirm.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)

            HStack {
                Spacer()
                switch stage {
                case .enter:
                    PINEntryView(verify: { pin in
                        firstPIN = pin
                        return true
                    }, onSuccess: {
                        stage = .confirm
                    })
                    .id("enter")
                case .confirm:
                    PINEntryView(verify: { $0 == firstPIN }, onSuccess: {
                        try? PINStore.set(firstPIN)
                        onComplete()
                    })
                    .id("confirm")
                }
                Spacer()
            }

            Spacer()

            PrimaryButton(title: "Complete Set Up", isEnabled: false) {}
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    NavigationStack { SetPINView(onComplete: {}) }
}
