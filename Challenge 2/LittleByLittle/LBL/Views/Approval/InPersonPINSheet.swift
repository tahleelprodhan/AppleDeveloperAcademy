import SwiftUI
import SwiftData

/// A parent is nearby: they type their PIN on the kid's phone to approve the chore
/// straight away, no photo needed.
struct InPersonPINSheet: View {
    let chore: Chore
    /// Tells the caller whether this approval reached the goal, so it can show the
    /// celebration.
    var onApproved: (Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ScrollingScreen {
            VStack(spacing: 24) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.onAccent)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(DesignSystem.Colors.accentYellow))
                    .accessibilityHidden(true) // decorative

                VStack(spacing: 4) {
                    Text("Parent approval")
                        .font(DesignSystem.Typography.headline(24))
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    Text("Hand the phone to a parent")
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                }

                ChoreSummaryCard(chore: chore, caption: "Chore completed")

                Text("Enter personal code to verify")
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.navyText)

                PINEntryView(verify: PINStore.verify, onSuccess: approve)

                Button { dismiss() } label: { Text("Cancel").frame(minWidth: 88, minHeight: DesignSystem.Metrics.minTapTarget).contentShape(Rectangle()) }
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
                    .frame(minHeight: DesignSystem.Metrics.minTapTarget)
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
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
