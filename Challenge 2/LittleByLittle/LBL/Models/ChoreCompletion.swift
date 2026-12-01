import Foundation
import SwiftData

/// One permanent record of a chore being approved. We keep the chore's title and value
/// as a copy (rather than only pointing at the Chore) so History stays accurate even if
/// a chore is later renamed or removed. This is what "$ saved" and the History screen
/// are built from.
@Model
final class ChoreCompletion: Identifiable {
    var id: UUID
    var choreTitle: String
    var value: Decimal
    var approvedAt: Date
    var goal: Goal?

    init(
        id: UUID = UUID(),
        choreTitle: String,
        value: Decimal,
        approvedAt: Date = .now,
        goal: Goal? = nil
    ) {
        self.id = id
        self.choreTitle = choreTitle
        self.value = value
        self.approvedAt = approvedAt
        self.goal = goal
    }
}
