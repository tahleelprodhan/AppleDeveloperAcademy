import Foundation
import SwiftData
import UIKit
import Testing
@testable import Little_By_Little

/// Tests for the rules the screens rely on: how much is saved, when a goal is reached,
/// what approve and reject do, how goals are created, and the PIN hash. Each test gets
/// its own throwaway database, so the app's real data and Keychain are never touched.
@MainActor
struct LBLTests {
    let context: ModelContext

    init() throws {
        let schema = Schema([ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self])
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]
        )
        context = ModelContext(container)
    }

    private func makeGoal(price: Decimal = 100, chores: [(String, Decimal)] = [("Wash dishes", 10)]) -> Goal {
        let goal = Goal(name: "New bike", price: price)
        context.insert(goal)
        for (index, entry) in chores.enumerated() {
            let chore = Chore(title: entry.0, value: entry.1, sortOrder: index, goal: goal)
            context.insert(chore)
            if !goal.chores.contains(where: { $0.id == chore.id }) { goal.chores.append(chore) }
        }
        return goal
    }

    private func chore(_ title: String, in goal: Goal) throws -> Chore {
        try #require(goal.chores.first { $0.title == title })
    }

    // MARK: Saved amount and progress

    @Test func savedAmountStartsAtZero() {
        let goal = makeGoal()
        #expect(goal.savedAmount == 0)
        #expect(goal.progress == 0)
    }

    @Test func savedAmountSumsApprovedChores() throws {
        let goal = makeGoal(chores: [("Wash dishes", 10), ("Clean room", 20)])
        ChoreRules.approve(try chore("Wash dishes", in: goal), in: context)
        ChoreRules.approve(try chore("Clean room", in: goal), in: context)
        #expect(goal.savedAmount == 30)
        #expect(goal.completions.count == 2)
        #expect(abs(goal.progress - 0.3) < 0.0001)
    }

    @Test func progressNeverPassesOne() throws {
        let goal = makeGoal(price: 10, chores: [("Mow lawn", 25)])
        ChoreRules.approve(try chore("Mow lawn", in: goal), in: context)
        #expect(goal.progress == 1)
    }

    @Test func progressIsZeroForFreeGoal() {
        #expect(makeGoal(price: 0).progress == 0)
    }

    // MARK: Approve

    @Test func approveClearsPhotoAndNote() throws {
        let goal = makeGoal()
        let dishes = try chore("Wash dishes", in: goal)
        dishes.status = .waitingForParent
        dishes.pendingPhoto = Data([1, 2, 3])
        dishes.parentNote = "Try again"
        dishes.submittedAt = .now

        ChoreRules.approve(dishes, in: context)

        #expect(dishes.status == .approved)
        #expect(dishes.pendingPhoto == nil)
        #expect(dishes.parentNote == nil)
        #expect(dishes.submittedAt == nil)
        #expect(goal.completions.first?.choreTitle == "Wash dishes")
    }

    @Test func approvingTwiceDoesNotDoubleCount() throws {
        let goal = makeGoal()
        let dishes = try chore("Wash dishes", in: goal)
        ChoreRules.approve(dishes, in: context)
        ChoreRules.approve(dishes, in: context)
        #expect(goal.savedAmount == 10)
    }

    @Test func celebratesOnlyOnTheApprovalThatReachesThePrice() throws {
        let goal = makeGoal(price: 30, chores: [("Wash dishes", 10), ("Clean room", 20), ("Vacuum", 10)])
        #expect(ChoreRules.approve(try chore("Wash dishes", in: goal), in: context) == false)
        #expect(goal.completedAt == nil)

        #expect(ChoreRules.approve(try chore("Clean room", in: goal), in: context) == true)
        #expect(goal.completedAt != nil)

        #expect(ChoreRules.approve(try chore("Vacuum", in: goal), in: context) == false)
    }

    // MARK: Reject

    @Test func rejectKeepsTrimmedNote() throws {
        let goal = makeGoal()
        let dishes = try chore("Wash dishes", in: goal)
        dishes.pendingPhoto = Data([1])
        ChoreRules.reject(dishes, note: "  Some plates are still dirty \n")
        #expect(dishes.status == .sentBack)
        #expect(dishes.parentNote == "Some plates are still dirty")
        #expect(dishes.pendingPhoto == nil)
        #expect(goal.savedAmount == 0)
    }

    @Test(arguments: [nil, "", "   \n"])
    func rejectDropsEmptyNote(note: String?) throws {
        let dishes = try chore("Wash dishes", in: makeGoal())
        ChoreRules.reject(dishes, note: note)
        #expect(dishes.parentNote == nil)
    }

    // MARK: Daily reset

    @Test func approvalFromYesterdayResetsToTodo() throws {
        let goal = makeGoal()
        let dishes = try chore("Wash dishes", in: goal)
        let now = Date()
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: now))
        ChoreRules.approve(dishes, in: context, now: yesterday)

        ChoreRules.resetStaleApprovals(for: goal, now: now)

        #expect(dishes.status == .todo)
        #expect(goal.savedAmount == 10) // history is kept
    }

    @Test func approvalFromTodayStaysApproved() throws {
        let goal = makeGoal()
        let dishes = try chore("Wash dishes", in: goal)
        let now = Date()
        ChoreRules.approve(dishes, in: context, now: now)

        ChoreRules.resetStaleApprovals(for: goal, now: now)

        #expect(dishes.status == .approved)
    }

    // MARK: Creating a goal (step 3)

    private func draft(price: String, chores: [(String, String)]) -> NewGoalDraft {
        let draft = NewGoalDraft()
        draft.name = "Game console"
        draft.priceText = price
        draft.chores = chores.map { ChoreDraft(title: $0.0, priceText: $0.1) }
        return draft
    }

    @Test func choresDoNotNeedToAddUpToThePrice() {
        let goal = draft(price: "400", chores: [("Wash dishes", "10"), ("Walk the dog", "5")])
        #expect(goal.canCreate)
        #expect(goal.oneRoundTotal == 15)
    }

    @Test func needsAtLeastOneChore() {
        #expect(!draft(price: "400", chores: []).canCreate)
    }

    @Test(arguments: [("", "10"), ("Vacuum", ""), ("Vacuum", "0"), ("Vacuum", "abc")])
    func everyChoreNeedsANameAndAmount(chore: (String, String)) {
        let goal = draft(price: "400", chores: [("Wash dishes", "10"), chore])
        #expect(!goal.canCreate)
    }

    @Test func daysAtFullPaceRoundsUp() {
        #expect(draft(price: "400", chores: [("Wash dishes", "10"), ("Walk the dog", "5")]).daysAtFullPace == 27)
        #expect(draft(price: "30", chores: [("Wash dishes", "10"), ("Clean room", "20")]).daysAtFullPace == 1)
        #expect(draft(price: "20", chores: [("Mow lawn", "25")]).daysAtFullPace == 1)
        #expect(draft(price: "", chores: [("Mow lawn", "25")]).daysAtFullPace == nil)
    }

    // MARK: Kept approval photos

    private func photoData(side: CGFloat = 2000) -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side * 0.75))
        let image = renderer.image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side * 0.75))
        }
        return image.jpegData(compressionQuality: 0.9)!
    }

    @Test func approvalKeepsASmallCopyOfThePhoto() throws {
        let goal = makeGoal()
        let dishes = try chore("Wash dishes", in: goal)
        let sentAt = Date(timeIntervalSinceNow: -600)
        dishes.pendingPhoto = photoData()
        dishes.submittedAt = sentAt
        dishes.status = .waitingForParent

        ChoreRules.approve(dishes, in: context)

        let completion = try #require(goal.completions.first)
        let kept = try #require(completion.photo.flatMap(UIImage.init(data:)))
        #expect(max(kept.size.width, kept.size.height) <= 640)
        #expect(completion.submittedAt == sentAt)
        #expect(!completion.wasApprovedInPerson)
        #expect(dishes.pendingPhoto == nil)
    }

    @Test func inPersonApprovalHasNoPhoto() throws {
        let goal = makeGoal()
        ChoreRules.approve(try chore("Wash dishes", in: goal), in: context)
        let completion = try #require(goal.completions.first)
        #expect(completion.photo == nil)
        #expect(completion.wasApprovedInPerson)
    }

    @Test func oldPhotosAreRemovedButApprovalsStay() throws {
        let goal = makeGoal(chores: [("Wash dishes", 10), ("Clean room", 20)])
        let old = Date(timeIntervalSinceNow: -Double(ChoreRules.photoKeepDays + 1) * 86_400)
        for (title, date) in [("Wash dishes", old), ("Clean room", Date.now)] {
            let item = try chore(title, in: goal)
            item.pendingPhoto = photoData(side: 200)
            item.submittedAt = date
            ChoreRules.approve(item, in: context, now: date)
        }

        ChoreRules.removeOldPhotos(for: goal)

        let oldOne = try #require(goal.completions.first { $0.choreTitle == "Wash dishes" })
        let newOne = try #require(goal.completions.first { $0.choreTitle == "Clean room" })
        #expect(oldOne.photo == nil)
        #expect(newOne.photo != nil)
        #expect(goal.savedAmount == 30)
    }

    @Test func completionsOfAChoreAreNewestFirst() throws {
        let goal = makeGoal(chores: [("Wash dishes", 10), ("Clean room", 20)])
        let dishes = try chore("Wash dishes", in: goal)
        ChoreRules.approve(dishes, in: context, now: Date(timeIntervalSinceNow: -2 * 86_400))
        dishes.status = .todo
        ChoreRules.approve(dishes, in: context, now: .now)
        ChoreRules.approve(try chore("Clean room", in: goal), in: context)

        let list = ChoreRules.completions(of: dishes)
        #expect(list.count == 2)
        #expect(list[0].approvedAt > list[1].approvedAt)
    }

    // MARK: Deleting chores

    @Test func deletingAChoreKeepsWhatWasSaved() throws {
        let goal = makeGoal(chores: [("Wash dishes", 10), ("Clean room", 20)])
        let dishes = try chore("Wash dishes", in: goal)
        ChoreRules.approve(dishes, in: context)

        ChoreRules.delete(dishes, in: context)

        #expect(goal.chores.map(\.title) == ["Clean room"])
        #expect(goal.savedAmount == 10)
        #expect(goal.completions.count == 1)
    }

    // MARK: PIN hashing (no Keychain needed)

    @Test func pinHashIsDeterministicAndSalted() {
        let salt = Data(repeating: 7, count: 16)
        let otherSalt = Data(repeating: 8, count: 16)
        #expect(PINStore.hash(pin: "1234", salt: salt) == PINStore.hash(pin: "1234", salt: salt))
        #expect(PINStore.hash(pin: "1234", salt: salt) != PINStore.hash(pin: "1235", salt: salt))
        #expect(PINStore.hash(pin: "1234", salt: salt) != PINStore.hash(pin: "1234", salt: otherSalt))
        #expect(PINStore.hash(pin: "1234", salt: salt).count == 32)
    }
}
