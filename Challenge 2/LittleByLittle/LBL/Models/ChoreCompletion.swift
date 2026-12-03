import Foundation
import SwiftData

/// A permanent record of one approved chore. It copies the chore's name and amount so
/// History stays correct even if the chore is renamed or deleted later. The "saved"
/// total and the History screen are both built from these.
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
