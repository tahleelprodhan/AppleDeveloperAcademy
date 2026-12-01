import SwiftUI
import SwiftData

@main
struct LBLApp: App {
    let modelContainer: ModelContainer = {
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
