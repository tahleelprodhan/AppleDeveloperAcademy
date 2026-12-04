import SwiftUI
import SwiftData

@main
struct LBLApp: App {
    let modelContainer: ModelContainer = {
        #if DEBUG
        if let demo = DemoMode.current { return DemoMode.container(for: demo) }
        #endif
        let schema = Schema([ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self])
        // Saved on the phone (not just in memory). Nothing ever leaves the device:
        // no sync, no server, no network calls.
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [configuration])
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                // Toolbar buttons like Cancel and Done use this. iOS's default blue is only
                // about 3.7:1 on the app's light-blue background.
                .tint(DesignSystem.Colors.primaryBlue)
        }
        .modelContainer(modelContainer)
    }
}

#if DEBUG
/// Debug-only shortcut to try the app without onboarding. In Xcode, go to Product > Scheme >
/// Edit Scheme > Run > Arguments and add `-LBLDemo goals` (sample goals), `-LBLDemo empty`
/// (the cardboard-box home) or `-LBLDemo onboarding` (PIN setup). It uses throwaway data, so your real data is untouched. If no
/// PIN was ever set on this device, the demo PIN is 1234.
enum DemoMode: String {
    case goals, empty, onboarding

    static var current: DemoMode? {
        UserDefaults.standard.string(forKey: "LBLDemo").flatMap(DemoMode.init(rawValue:))
    }

    @MainActor
    static func container(for mode: DemoMode) -> ModelContainer {
        let schema = Schema([ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        // Demo data skips onboarding, so make sure there's a PIN to test with.
        if !PINStore.isSet { try? PINStore.set("1234") }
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
        case .onboarding:
            break // no parent yet, so the app starts at "Create a parent PIN"
        }
        return container
    }
}
#endif
