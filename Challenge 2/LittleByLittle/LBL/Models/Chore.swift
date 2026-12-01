import Foundation
import SwiftData

/// Where a chore stands right now. The mockups show a different icon for each case:
/// empty circle (todo), yellow clock (waitingForParent), green check (approved),
/// red X (sentBack).
enum ChoreStatus: String, Codable {
    case todo
    case waitingForParent
    case approved
    case sentBack
}

@Model
final class Chore: Identifiable {
    var id: UUID
    var title: String
    var value: Decimal
    /// Keeps the chore list in the order the parent arranged it when creating the goal.
    var sortOrder: Int
    var goal: Goal?
    var status: ChoreStatus

    /// Set when a parent sends a chore back; shown as "Parent note: ..." under the row.
    var parentNote: String?

    /// The photo a child submitted for "Send a photo" approval. Deleted as soon as the
    /// chore is approved or rejected — we never keep a photo longer than we need it.
    @Attribute(.externalStorage) var pendingPhoto: Data?

    /// When the child submitted a photo for review (shown as "Sent 4:12 PM").
    var submittedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        value: Decimal,
        sortOrder: Int,
        goal: Goal? = nil,
        status: ChoreStatus = .todo,
        parentNote: String? = nil,
        pendingPhoto: Data? = nil,
        submittedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.value = value
        self.sortOrder = sortOrder
        self.goal = goal
        self.status = status
        self.parentNote = parentNote
        self.pendingPhoto = pendingPhoto
        self.submittedAt = submittedAt
    }
}
