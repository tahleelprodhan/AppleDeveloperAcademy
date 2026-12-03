import Foundation
import SwiftData

/// Sample data for #Preview only — never linked into the real app target's runtime path.
/// Mirrors the mockups: a "New bike" goal priced at $300 with $174 saved so far.
@MainActor
enum SampleData {
    static let container: ModelContainer = {
        let schema = Schema([ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        populate(container.mainContext)
        return container
    }()

    @discardableResult
    static func populate(_ context: ModelContext) -> Goal {
        let parent = ParentAccount(name: "Jordan Parker", email: "jordan@example.com")
        context.insert(parent)

        let goal = Goal(name: "New bike", price: 300, createdAt: Date(timeIntervalSinceNow: -60 * 60 * 24 * 120), itemID: "bike")
        context.insert(goal)

        let starterChores: [(String, Decimal, ChoreStatus)] = [
            ("Wash dishes", 10, .approved),
            ("Take out trash", 5, .approved),
            ("Clean room", 20, .approved),
            ("Yard clean-up", 15, .approved),
            ("Vacuum", 10, .waitingForParent)
        ]
        for (index, entry) in starterChores.enumerated() {
            let chore = Chore(title: entry.0, value: entry.1, sortOrder: index, goal: goal, status: entry.2)
            if entry.2 == .waitingForParent {
                chore.submittedAt = Date()
            }
            goal.chores.append(chore)
            context.insert(chore)
        }

        // History across a few months, totaling $174 saved.
        let calendar = Calendar.current
        let history: [(String, Decimal, Int, Int)] = [ // title, value, monthsAgo, day
            ("Washed dishes", 10, 0, 3),
            ("Mowing the lawn", 15, 0, 5),
            ("Cleaned room", 20, 0, 12),
            ("Took out trash", 5, 0, 16),
            ("Put clothes away", 10, 0, 19),
            ("Vacuumed", 10, 1, 8),
            ("Cleaned bathroom", 15, 1, 20),
            ("Washed dishes", 10, 2, 2),
            ("Yard clean-up", 15, 2, 14),
            ("Took out trash", 5, 2, 25),
            ("Cleaned room", 20, 3, 6),
            ("Washed dishes", 10, 3, 18),
            ("Put clothes away", 10, 3, 27),
            ("Took out trash", 5, 3, 29),
            ("Vacuumed", 14, 3, 30)
        ]
        for entry in history {
            guard let monthDate = calendar.date(byAdding: .month, value: -entry.2, to: Date()),
                  let day = calendar.date(bySetting: .day, value: entry.3, of: monthDate) else { continue }
            let completion = ChoreCompletion(choreTitle: entry.0, value: entry.1, approvedAt: day, goal: goal)
            goal.completions.append(completion)
            context.insert(completion)
        }

        return goal
    }
}
