import SwiftUI

/// The only setup screen: the parent picks a PIN and types it again to confirm. It moves
/// on by itself after the 4th digit. If the two don't match, it starts over and says why.
struct SetPINView: View {
    var onComplete: () -> Void

    @State private var stage: Stage = .enter
    @State private var firstPIN = ""
    @State private var message: String?

    private enum Stage { case enter, confirm }

    var body: some View {
        ScrollingScreen {
            VStack(alignment: .leading, spacing: 24) {
                Spacer()

                VStack(spacing: 10) {
                    Image(systemName: "lock.fill")
                        .font(.title2)
                        .foregroundStyle(DesignSystem.Colors.onAccent)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(DesignSystem.Colors.accentYellow))
                        .accessibilityHidden(true) // decorative
                        .padding(.bottom, 6)
                    Text(stage == .enter ? "Create a parent PIN" : "Enter the same PIN again")
                        .font(DesignSystem.Typography.headline())
                        .multilineTextAlignment(.center)
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    Text(stage == .enter
                         ? "Parents use it to approve chores. Kids shouldn't know it."
                         : "Just to be sure there's no typo.")
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)

                PINEntryView(
                    verify: { pin in
                        switch stage {
                        case .enter:
                            firstPIN = pin
                            return true
                        case .confirm:
                            guard pin == firstPIN else {
                                // Start over: the parent may not remember which one was the typo.
                                message = "Those didn't match. Choose your PIN again."
                                firstPIN = ""
                                stage = .enter
                                return false
                            }
                            return true
                        }
                    },
                    onSuccess: {
                        switch stage {
                        case .enter:
                            message = nil
                            stage = .confirm
                        case .confirm:
                            do {
                                try PINStore.set(firstPIN)
                                onComplete()
                            } catch {
                                message = "Couldn't save the PIN. Please try again."
                                firstPIN = ""
                                stage = .enter
                            }
                        }
                    },
                    resetKey: stage == .enter ? 0 : 1,
                    limitsAttempts: false,
                    wrongPINMessage: nil
                )
                .frame(maxWidth: .infinity)

                PINMessage(text: message)
                    .frame(maxWidth: .infinity)

                Spacer()
                Spacer()
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    NavigationStack { SetPINView(onComplete: {}) }
}
