import Foundation
import SwiftData

/// A permanent record of one approved chore. It copies the chore's name and amount so
/// History stays correct even if the chore is renamed or deleted later. The "saved"
/// total and the History screen are both built from these.
///
/// For chores approved from a photo it also keeps when the photo was sent and a small copy
/// of it (about 50 KB), so a parent can look back at it. Those copies are deleted after
/// `ChoreRules.photoKeepDays` days; the rest of the record stays.
@Model
final class ChoreCompletion: Identifiable {
    var id: UUID
    var choreTitle: String
    var value: Decimal
    var approvedAt: Date
    var goal: Goal?
    /// When the kid sent the photo. Nil when a parent approved it in person.
    var submittedAt: Date?
    @Attribute(.externalStorage) var photo: Data?

    init(
        id: UUID = UUID(),
        choreTitle: String,
        value: Decimal,
        approvedAt: Date = .now,
        goal: Goal? = nil,
        submittedAt: Date? = nil,
        photo: Data? = nil
    ) {
        self.id = id
        self.choreTitle = choreTitle
        self.value = value
        self.approvedAt = approvedAt
        self.goal = goal
        self.submittedAt = submittedAt
        self.photo = photo
    }

    var wasApprovedInPerson: Bool { submittedAt == nil }
}
