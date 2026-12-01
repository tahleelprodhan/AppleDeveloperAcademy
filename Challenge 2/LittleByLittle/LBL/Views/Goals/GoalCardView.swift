import SwiftUI

/// The blue photo card shown at the top of both the Goals carousel and the Chores
/// screen. Falls back to a mountain placeholder when there's no goal photo yet, and
/// shows a small badge when a chore is waiting for a parent to review it.
struct GoalCardView: View {
    let goal: Goal
    var isCompact: Bool = false

    private var hasPendingReview: Bool {
        goal.chores.contains { $0.status == .waitingForParent }
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius)
                    .fill(DesignSystem.Colors.primaryBlue)
                if let photoData = goal.photo, let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))
                } else {
                    Image(systemName: "mountain.2.fill")
                        .font(.system(size: isCompact ? 44 : 64))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .frame(height: isCompact ? 140 : 280)
            .clipped()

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
