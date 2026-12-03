import SwiftUI
import SwiftData

@main
struct LBLApp: App {
    let modelContainer: ModelContainer = {
        #if DEBUG
        if let demo = DemoMode.current { return DemoMode.container(for: demo) }
        #endif
        let schema = Schema([ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self])
        // Not in-memory: this is the app's real on-device store. Everything stays local —
        // there is no sync, no backend, and no network access anywhere in this target.
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [configuration])
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}

#if DEBUG
/// Debug-only shortcut for trying the UI without onboarding. In Xcode: Product > Scheme >
/// Edit Scheme > Run > Arguments, add `-LBLDemo goals` (sample goals) or `-LBLDemo empty`
/// (the cardboard-box home). Uses throwaway in-memory data; your real data is untouched.
enum DemoMode: String {
    case goals, empty

    static var current: DemoMode? {
        UserDefaults.standard.string(forKey: "LBLDemo").flatMap(DemoMode.init(rawValue:))
    }

    @MainActor
    static func container(for mode: DemoMode) -> ModelContainer {
        let schema = Schema([ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        switch mode {
        case .goals:
            SampleData.populate(context)
            let console = Goal(name: "Game console", price: 250, itemID: "console")
            context.insert(console)
            for (index, entry) in [("Walk the dog", Decimal(50)), ("Fold laundry", 100), ("Wash the car", 100)].enumerated() {
                let chore = Chore(title: entry.0, value: entry.1, sortOrder: index, goal: console)
                context.insert(chore)
                console.chores.append(chore)
            }
        case .empty:
            context.insert(ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
        }
        return container
    }
}
#endif
