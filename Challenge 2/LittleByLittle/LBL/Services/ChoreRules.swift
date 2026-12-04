import Foundation
import SwiftData
import UIKit

/// All the rules for what happens to chores live here instead of inside the screens,
/// so changing a rule means editing one function.
enum ChoreRules {

    /// How long a small copy of each approved chore's photo is kept, so parents can look
    /// back at it. About 50 KB each: even 5 photo chores a day stays under 10 MB.
    static let photoKeepDays = 30

    /// Approves a chore: saves a permanent record of it (used for History and the saved
    /// total) with a small copy of the photo, clears the chore for next time, and marks the
    /// goal as reached if this approval got there.
    /// Returns true when this approval reached the goal, so the caller can celebrate.
    @discardableResult
    static func approve(_ chore: Chore, in context: ModelContext, now: Date = .now) -> Bool {
        guard let goal = chore.goal, chore.status != .approved else { return false }
        let savedBefore = goal.savedAmount

        let keptPhoto = chore.pendingPhoto
            .flatMap(UIImage.init(data:))
            .flatMap { ImageCompression.jpegData(from: $0, maxDimension: 640, quality: 0.6) }
        let completion = ChoreCompletion(
            choreTitle: chore.title,
            value: chore.value,
            approvedAt: now,
            goal: goal,
            submittedAt: chore.submittedAt,
            photo: keptPhoto
        )

        chore.status = .approved
        chore.parentNote = nil
        chore.pendingPhoto = nil
        chore.submittedAt = nil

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

    /// True only for the one approval that takes the goal from below the price to the
    /// price or above. The celebration relies on this to show exactly once.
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

    /// Deletes a chore from its goal. Money it already earned stays saved: History and the
    /// saved total come from approval records, which are separate from the chore.
    static func delete(_ chore: Chore, in context: ModelContext) {
        chore.goal?.chores.removeAll { $0.id == chore.id }
        context.delete(chore)
    }

    /// Deletes the kept photos of approvals older than `photoKeepDays`. The approval itself
    /// stays in History. Called with resetStaleApprovals when the goal screens appear.
    static func removeOldPhotos(for goal: Goal, now: Date = .now) {
        let cutoff = now.addingTimeInterval(-Double(photoKeepDays) * 24 * 60 * 60)
        for completion in goal.completions where completion.photo != nil && completion.approvedAt < cutoff {
            completion.photo = nil
        }
    }

    /// The approvals of one chore, newest first. Matched by name, like resetStaleApprovals.
    static func completions(of chore: Chore) -> [ChoreCompletion] {
        guard let goal = chore.goal else { return [] }
        var seen = Set<UUID>()
        return goal.completions
            .filter { $0.choreTitle == chore.title && seen.insert($0.id).inserted }
            .sorted { $0.approvedAt > $1.approvedAt }
    }

    /// Chores can be done more than once. After approval a chore shows a green check for
    /// the rest of that day, then becomes available again. The goals and chores screens
    /// call this when they appear, to reset earlier days' checks. To change how long a
    /// check lasts, change this one function.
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
