import SwiftUI

/// Screen 09: a parent hands the phone back and enters their PIN right there to approve
/// the chore immediately — no photo involved.
struct InPersonPINSheet: View {
    let chore: Chore
    /// Passes whether this approval just reached the goal, so the caller can show the
    /// celebration screen.
    var onApproved: (Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "lock.fill")
                .font(.title2)
                .foregroundStyle(DesignSystem.Colors.navyText)
                .frame(width: 56, height: 56)
                .background(Circle().fill(DesignSystem.Colors.accentYellow))

            VStack(spacing: 4) {
                Text("Parent approval")
                    .font(DesignSystem.Typography.headline(24))
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text("Hand the phone to a parent")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ChoreSummaryCard(chore: chore, caption: "Chore completed")

            Text("Enter personal code to verify")
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.navyText)

            PINEntryView(verify: PINStore.verify, onSuccess: approve)

            PrimaryButton(title: "Done", isEnabled: false) {}

            Button("Cancel") { dismiss() }
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
                .frame(minHeight: DesignSystem.Metrics.minTapTarget)
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func approve() {
        let reachedGoal = ChoreRules.approve(chore, in: modelContext)
        onApproved(reachedGoal)
    }
}

#Preview {
    InPersonPINSheet(chore: SampleData.populate(SampleData.container.mainContext).chores[0], onApproved: { _ in })
}
