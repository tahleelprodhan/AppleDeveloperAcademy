import SwiftUI

/// The goal banner at the top of the Chores screen: the goal's picture (catalog item,
/// the parent's photo, or the cardboard box) on a blue card, with a small badge when a
/// chore is waiting for a parent to review it.
struct GoalCardView: View {
    let goal: Goal
    var isCompact: Bool = false

    private var hasPendingReview: Bool {
        goal.chores.contains { $0.status == .waitingForParent }
    }

    private var hasPhoto: Bool { goal.item == nil && goal.photo != nil }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [DesignSystem.Colors.primaryBlue, DesignSystem.Colors.primaryBlue.opacity(0.78)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                GoalArtwork(goal: goal)
                    .padding(hasPhoto ? 0 : (isCompact ? 14 : 28))
                    .shadow(color: .black.opacity(hasPhoto ? 0 : 0.18), radius: 10, y: 6)
            }
            .frame(height: isCompact ? 150 : 280)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))

            if hasPendingReview {
                Circle()
                    .fill(DesignSystem.Colors.accentYellow)
                    .frame(width: 16, height: 16)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .padding(10)
                    .accessibilityLabel("A chore is waiting for review")
            }
        }
    }
}
