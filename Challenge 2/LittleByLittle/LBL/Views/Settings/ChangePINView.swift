import SwiftUI

/// Changes the parent PIN from Account settings, in three steps: the current PIN, the new
/// one, then the new one again. If the two new ones don't match, it goes back to step 2
/// and says why, instead of shaking forever on the confirm step.
struct ChangePINView: View {
    var onComplete: () -> Void

    @State private var stage: Stage = PINStore.isSet ? .current : .new
    @State private var newPIN = ""
    @State private var message: String?

    private enum Stage: Int, CaseIterable { case current, new, confirm }

    /// Debug builds with demo data may have no PIN yet; then there's nothing to check first.
    private let skipsCurrent = !PINStore.isSet

    var body: some View {
        ScrollingScreen {
            VStack(spacing: 24) {
                Spacer()

                stepDots

                VStack(spacing: 8) {
                    Text(title)
                        .font(DesignSystem.Typography.headline(24))
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .contentTransition(.opacity)
                .animation(.easeInOut(duration: 0.2), value: stage)

                PINEntryView(
                    verify: verify,
                    onSuccess: advance,
                    resetKey: stage.rawValue,
                    limitsAttempts: stage == .current,
                    wrongPINMessage: nil
                )

                PINMessage(text: message)

                Spacer()
                Spacer()
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationTitle("Change PIN")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Three small dots that show which step the parent is on.
    private var stepDots: some View {
        let stages = skipsCurrent ? [Stage.new, .confirm] : Stage.allCases
        return HStack(spacing: 8) {
            ForEach(stages, id: \.self) { step in
                Capsule()
                    .fill(step.rawValue <= stage.rawValue ? DesignSystem.Colors.primaryBlue : DesignSystem.Colors.cardBorder)
                    .frame(width: step == stage ? 22 : 8, height: 8)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: stage)
        .accessibilityHidden(true)
    }

    private func verify(_ pin: String) -> Bool {
        switch stage {
        case .current:
            guard PINStore.verify(pin) else {
                message = "That's not your current PIN. Try again."
                return false
            }
            return true
        case .new:
            newPIN = pin
            return true
        case .confirm:
            guard pin == newPIN else {
                // Start the new PIN over: the parent may not remember which one was the typo.
                message = "Those didn't match. Choose your new PIN again."
                newPIN = ""
                stage = .new
                return false
            }
            return true
        }
    }

    private func advance() {
        switch stage {
        case .current:
            message = nil
            stage = .new
        case .new:
            message = nil
            stage = .confirm
        case .confirm:
            do {
                try PINStore.set(newPIN)
                onComplete()
            } catch {
                message = "Couldn't save the new PIN. Please try again."
                newPIN = ""
                stage = .new
            }
        }
    }

    private var title: String {
        switch stage {
        case .current: "Enter your current PIN"
        case .new: "Choose a new PIN"
        case .confirm: "Enter the new PIN again"
        }
    }

    private var subtitle: String {
        switch stage {
        case .current: "This makes sure it's really you."
        case .new: "Pick 4 digits your kids don't know."
        case .confirm: "Just to be sure there's no typo."
        }
    }
}

/// The line under the PIN boxes that explains what went wrong. It keeps its height when
/// empty so the boxes don't jump.
struct PINMessage: View {
    let text: String?

    var body: some View {
        Text(text ?? " ")
            .font(.footnote.bold())
            .foregroundStyle(DesignSystem.Colors.dangerRed)
            .multilineTextAlignment(.center)
            .frame(minHeight: 36, alignment: .top)
            .animation(.easeInOut(duration: 0.2), value: text)
            .accessibilityHidden(text == nil)
    }
}

#Preview {
    NavigationStack { ChangePINView(onComplete: {}) }
}
