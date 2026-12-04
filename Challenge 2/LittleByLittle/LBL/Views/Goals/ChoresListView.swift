import SwiftUI

/// A goal's chores screen: the goal banner, progress, and the list of chores. Tapping a
/// to-do or sent-back chore starts getting it approved, a waiting one opens the parent
/// review, and a done one shows when it was done and its photo. Parents can add chores
/// here with their PIN.
struct ChoresListView: View {
    let goal: Goal

    @State private var choreForApproval: Chore?
    @State private var choreForReview: Chore?
    @State private var choreForDetails: Chore?
    @State private var showingAddChore = false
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

                    addChoreButton
                }
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationTitle(goal.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            ChoreRules.resetStaleApprovals(for: goal)
            ChoreRules.removeOldPhotos(for: goal)
        }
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
        .sheet(item: $choreForDetails) { chore in
            ChoreCompletionsSheet(chore: chore)
        }
        .sheet(isPresented: $showingAddChore) {
            AddChoreSheet(goal: goal) { title in
                toastMessage = "\(title) added"
            }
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
            choreForDetails = chore
        }
    }

    /// Dashed "Add a chore" row under the list. It asks for the parent PIN first.
    private var addChoreButton: some View {
        Button { showingAddChore = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                Text("Add a chore")
                Spacer()
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }
            .font(.subheadline.bold())
            .foregroundStyle(DesignSystem.Colors.primaryBlue)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius)
                    .strokeBorder(DesignSystem.Colors.primaryBlue.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Add a chore. Needs the parent PIN.")
    }
}

/// One chore row: name, amount and a status icon. A sent-back chore also gets a red
/// border and the parent's note.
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
            if chore.status == .sentBack {
                // Said in words too, not only with the red border.
                Text(chore.parentNote.map { "Parent note: \($0)" } ?? "Sent back. Try again.")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
            } else if chore.status == .waitingForParent {
                Text("Waiting for parent")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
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
            Image(systemName: "circle").foregroundStyle(DesignSystem.Colors.secondaryText)
        case .waitingForParent:
            Image(systemName: "clock.circle.fill").foregroundStyle(DesignSystem.Colors.onAccent, DesignSystem.Colors.accentYellow)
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
