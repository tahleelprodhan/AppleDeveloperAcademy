import Foundation
import SwiftData

@Model
final class Goal: Identifiable {
    var id: UUID
    var name: String
    var price: Decimal
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date
    /// When the goal was reached. Also stops the celebration from showing twice.
    var completedAt: Date?
    /// The catalog item shown in 3D (e.g. "bike"). Nil for a "Something else" goal,
    /// which shows the parent's photo or the cardboard box instead.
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
    /// Total of every approved chore for this goal. It's added up from the approval
    /// history instead of kept as a running total, so it can never get out of sync.
    /// Each record is counted once, because SwiftData can occasionally list one twice.
    var savedAmount: Decimal {
        var seen = Set<UUID>()
        return completions.reduce(Decimal(0)) { sum, completion in
            guard seen.insert(completion.id).inserted else { return sum }
            return sum + completion.value
        }
    }

    /// How much of the price is saved, from 0 to 1. Capped at 1 so the progress bar
    /// never overflows.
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
