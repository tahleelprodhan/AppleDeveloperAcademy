import SwiftUI
import SwiftData

/// Chooses between first-time setup and the main app. Setup counts as done once a
/// parent account exists and a PIN is set; there's no separate "finished setup" flag
/// that could get out of sync.
struct RootView: View {
    @Query private var parents: [ParentAccount]
    @State private var pinIsSet = Self.startsWithPIN

    var body: some View {
        if let parent = parents.first, pinIsSet {
            MainFlow(parent: parent)
        } else {
            OnboardingFlow(onComplete: { pinIsSet = true })
        }
    }

    private static var startsWithPIN: Bool {
        #if DEBUG
        if DemoMode.current != nil { return true }
        #endif
        return PINStore.isSet
    }
}

/// Shows the cardboard-box home until the family creates their first goal, then the
/// goals home. Once there's a goal, the box home doesn't come back, even if every goal
/// is finished.
private struct MainFlow: View {
    let parent: ParentAccount
    @Query(sort: \Goal.createdAt) private var goals: [Goal]

    var body: some View {
        NavigationStack {
            Group {
                if goals.isEmpty {
                    WelcomeView(parent: parent)
                } else {
                    GoalsCarouselView(parent: parent)
                }
            }
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.35), value: goals.isEmpty)
        }
    }
}

// RootView picks its screen from the saved PIN, so these previews show each screen directly.
#Preview("Main app") {
    MainFlow(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
        .modelContainer(SampleData.container)
}

#Preview("No goals yet") {
    MainFlow(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
        .modelContainer(for: [ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self], inMemory: true)
}

#Preview("Onboarding") {
    OnboardingFlow(onComplete: {})
        .modelContainer(for: [ParentAccount.self, Goal.self, Chore.self, ChoreCompletion.self], inMemory: true)
}
