import SwiftUI

/// Full-screen celebration shown the moment an approval reaches the goal's price.
/// "Continue" just closes it; the goal is already marked as reached.
struct CelebrationView: View {
    let goal: Goal

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            DesignSystem.Colors.primaryBlue.ignoresSafeArea()

            if !reduceMotion {
                ConfettiView()
            }

            VStack(spacing: 28) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(DesignSystem.Colors.accentYellow)
                        .frame(width: 180, height: 180)
                    GoalArtwork(goal: goal)
                        .frame(width: 130, height: 130)
                        .clipShape(Circle())
                }
                .accessibilityHidden(true)

                VStack(spacing: 8) {
                    Text("Goal reached!")
                        .font(DesignSystem.Typography.headline(30))
                        .foregroundStyle(.white)
                    Text("You saved \(CurrencyFormatter.string(from: goal.price)) for your \(goal.name).")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                }

                Spacer()

                PrimaryButton(title: "Continue") { dismiss() }
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

#Preview {
    CelebrationView(goal: SampleData.populate(SampleData.container.mainContext))
}
