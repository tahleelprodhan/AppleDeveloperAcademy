import SwiftUI

/// Screen 07: the compact goal card, progress bar, and the chore list itself. Tapping a
/// to-do or sent-back chore starts the approval flow; tapping a waiting chore opens the
/// parent review for it.
struct ChoresListView: View {
    let goal: Goal

    @State private var choreForApproval: Chore?
    @State private var choreForReview: Chore?
    @State private var toastMessage: String?
    @State private var completedGoalForCelebration: Goal?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                GoalCardView(goal: goal, isCompact: true)
                GoalProgressBar(goal: goal)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Chores")
                        .font(.headline)
                        .foregroundStyle(DesignSystem.Colors.navyText)

                    ForEach(goal.choresSortedForDisplay) { chore in
                        ChoreRow(chore: chore)
                            .contentShape(Rectangle())
                            .onTapGesture { handleTap(chore) }
                    }

                    if goal.chores.count > 4 {
                        Text("Scroll to see all chores")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationTitle(goal.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { ChoreRules.resetStaleApprovals(for: goal) }
        .toast(isPresented: Binding(get: { toastMessage != nil }, set: { if !$0 { toastMessage = nil } }),
               message: toastMessage ?? "")
        .sheet(item: $choreForApproval) { chore in
            ChooseMethodSheet(
                chore: chore,
                onApproved: { reachedGoal in
                    let goal = chore.goal
                    choreForApproval = nil
                    if reachedGoal { completedGoalForCelebration = goal }
                },
                onPhotoSubmitted: {
                    choreForApproval = nil
                    toastMessage = "Photo uploaded"
                }
            )
        }
        .navigationDestination(item: $choreForReview) { chore in
            ParentReviewView(
                chore: chore,
                onApproved: { reachedGoal in
                    let goal = chore.goal
                    choreForReview = nil
                    if reachedGoal { completedGoalForCelebration = goal }
                },
                onRejected: {
                    choreForReview = nil
                    toastMessage = "Chore sent back"
                }
            )
        }
        .fullScreenCover(item: $completedGoalForCelebration) { goal in
            CelebrationView(goal: goal)
        }
    }

    private func handleTap(_ chore: Chore) {
        switch chore.status {
        case .todo, .sentBack:
            choreForApproval = chore
        case .waitingForParent:
            choreForReview = chore
        case .approved:
            break
        }
    }
}

/// One chore row: title, value, a status icon, and — only when the chore was sent back —
/// a red border and the parent's note.
struct ChoreRow: View {
    let chore: Chore

    private var borderColor: Color {
        chore.status == .sentBack ? DesignSystem.Colors.dangerRed : DesignSystem.Colors.cardBorder
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(chore.title)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Spacer()
                Text(CurrencyFormatter.string(from: chore.value))
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
                    .font(.subheadline.bold())
                statusIcon
            }
            if chore.status == .sentBack, let note = chore.parentNote {
                Text("Parent note: \(note)")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
            } else if chore.status == .waitingForParent {
                Text("Waiting for parent")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .cardStyle(borderColor: borderColor)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch chore.status {
        case .approved:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(DesignSystem.Colors.successGreen)
        case .todo:
            Image(systemName: "circle").foregroundStyle(.secondary)
        case .waitingForParent:
            Image(systemName: "clock.fill").foregroundStyle(DesignSystem.Colors.accentYellow)
        case .sentBack:
            Image(systemName: "xmark.circle.fill").foregroundStyle(DesignSystem.Colors.dangerRed)
        }
    }

    private var accessibilityLabel: String {
        let statusText: String
        switch chore.status {
        case .approved: statusText = "approved"
        case .todo: statusText = "to do"
        case .waitingForParent: statusText = "waiting for parent"
        case .sentBack: statusText = "sent back" + (chore.parentNote.map { ", note: \($0)" } ?? "")
        }
        return "\(chore.title), \(CurrencyFormatter.string(from: chore.value)), \(statusText)"
    }
}

#Preview {
    NavigationStack {
        ChoresListView(goal: SampleData.populate(SampleData.container.mainContext))
    }
    .modelContainer(SampleData.container)
}
