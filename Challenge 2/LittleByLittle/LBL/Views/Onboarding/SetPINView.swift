import SwiftUI

/// The only setup screen: the parent picks a PIN and types it again to confirm. It moves
/// on by itself after the 4th digit, and a mismatch shakes and clears like any wrong PIN.
struct SetPINView: View {
    var onComplete: () -> Void

    @State private var stage: Stage = .enter
    @State private var firstPIN = ""

    private enum Stage { case enter, confirm }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()

            VStack(spacing: 10) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.onAccent)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(DesignSystem.Colors.accentYellow))
                    .padding(.bottom, 6)
                Text(stage == .enter ? "Create a parent PIN" : "Enter it again")
                    .font(DesignSystem.Typography.headline())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text(stage == .enter
                     ? "Parents use it to approve chores. Kids shouldn't know it."
                     : "Enter it again to confirm.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)

            PINEntryView(
                verify: { pin in
                    switch stage {
                    case .enter: firstPIN = pin; return true
                    case .confirm: return pin == firstPIN
                    }
                },
                onSuccess: {
                    switch stage {
                    case .enter: stage = .confirm
                    case .confirm:
                        try? PINStore.set(firstPIN)
                        onComplete()
                    }
                },
                resetKey: stage == .enter ? 0 : 1
            )
            .frame(maxWidth: .infinity)

            Spacer()
            Spacer()
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    NavigationStack { SetPINView(onComplete: {}) }
}
