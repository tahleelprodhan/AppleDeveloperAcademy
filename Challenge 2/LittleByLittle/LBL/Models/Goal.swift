import Foundation
import SwiftData

@Model
final class Goal: Identifiable {
    var id: UUID
    var name: String
    var price: Decimal
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date
    /// Set once savedAmount reaches price; drives the "completed" state and keeps a
    /// finished goal from re-triggering the celebration screen.
    var completedAt: Date?
    /// Which GoalItem from the catalog this goal shows in 3D (e.g. "bike"); nil for a
    /// "Something else" goal, which shows the parent's photo or the cardboard box.
    var itemID: String?

    @Relationship(deleteRule: .cascade, inverse: \Chore.goal)
    var chores: [Chore] = []

    @Relationship(deleteRule: .cascade, inverse: \ChoreCompletion.goal)
    var completions: [ChoreCompletion] = []

    init(
        id: UUID = UUID(),
        name: String,
        price: Decimal,
        photo: Data? = nil,
        createdAt: Date = .now,
        completedAt: Date? = nil,
        itemID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.price = price
        self.photo = photo
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.itemID = itemID
    }
}

extension Goal {
    /// Sum of every approved chore for this goal. This is the single source of truth for
    /// "how much has been saved" — we never store a running total, so it can't drift out
    /// of sync with the approval history. Deduplicates by id to protect against SwiftData
    /// inverse-relationship double-insertion.
    var savedAmount: Decimal {
        var seen = Set<UUID>()
        return completions.reduce(Decimal(0)) { sum, completion in
            guard seen.insert(completion.id).inserted else { return sum }
            return sum + completion.value
        }
    }

    /// Fraction of the price saved so far, clamped to [0, 1] so a progress bar never
    /// overshoots even if a goal somehow ends up over-saved.
    var progress: Double {
        guard price > 0 else { return 0 }
        let fraction = (savedAmount / price) as NSDecimalNumber
        return min(1.0, max(0.0, fraction.doubleValue))
    }

    var choresSortedForDisplay: [Chore] {
        var seen = Set<UUID>()
        return chores
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.sortOrder < $1.sortOrder }
    }
}
