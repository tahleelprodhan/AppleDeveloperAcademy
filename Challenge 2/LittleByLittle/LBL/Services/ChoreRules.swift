import Foundation
import SwiftData

/// All the "what happens when" logic for chores lives here, in one place, instead of
/// scattered across views — so when the rules change (and they will, this is a student
/// project), there's exactly one function to edit per rule.
enum ChoreRules {

    /// Approves a chore: logs a ChoreCompletion (the permanent record History and
    /// savedAmount are built from), clears the submitted photo, and marks the goal
    /// completed if this approval was the one that reached the price.
    /// Returns true if this approval just reached the goal, so the caller can show
    /// the celebration screen.
    @discardableResult
    static func approve(_ chore: Chore, in context: ModelContext, now: Date = .now) -> Bool {
        guard let goal = chore.goal, chore.status != .approved else { return false }
        let savedBefore = goal.savedAmount

        chore.status = .approved
        chore.parentNote = nil
        chore.pendingPhoto = nil
        chore.submittedAt = nil

        let completion = ChoreCompletion(choreTitle: chore.title, value: chore.value, approvedAt: now, goal: goal)
        context.insert(completion)
        if !goal.completions.contains(where: { $0.id == completion.id }) {
            goal.completions.append(completion)
        }

        if didReachGoal(goal, savedBefore: savedBefore) {
            goal.completedAt = now
            return true
        }
        return false
    }

    /// A goal is "just reached" only on the approval that pushes it from below price to
    /// at-or-above price, and only once — this is what the celebration screen keys off.
    static func didReachGoal(_ goal: Goal, savedBefore: Decimal) -> Bool {
        goal.completedAt == nil && savedBefore < goal.price && goal.savedAmount >= goal.price
    }

    /// Sends a chore back to the child with an optional note explaining what to fix.
    static func reject(_ chore: Chore, note: String?) {
        chore.status = .sentBack
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        chore.parentNote = (trimmed?.isEmpty ?? true) ? nil : trimmed
        chore.pendingPhoto = nil
        chore.submittedAt = nil
    }

    /// Assumption (see README): a chore can be completed more than once. Once approved it
    /// shows a green check for the rest of that calendar day, then becomes available again
    /// — so this function is called whenever the Goals/Chores screens appear, to roll any
    /// stale approvals back to .todo. Centralizing the "how long does a check mark last"
    /// rule here means changing it later is a one-line edit.
    static func resetStaleApprovals(for goal: Goal, calendar: Calendar = .current, now: Date = .now) {
        for chore in goal.chores where chore.status == .approved {
            let lastApproval = goal.completions
                .filter { $0.choreTitle == chore.title }
                .max { $0.approvedAt < $1.approvedAt }
            guard let approvedAt = lastApproval?.approvedAt else { continue }
            if !calendar.isDate(approvedAt, inSameDayAs: now) {
                chore.status = .todo
            }
        }
    }
}
