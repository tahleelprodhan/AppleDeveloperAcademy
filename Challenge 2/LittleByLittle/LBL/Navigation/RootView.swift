import SwiftUI
import SwiftData

/// Decides between the one-time onboarding flow and the main app, based purely on
/// whether a ParentAccount exists and a PIN has been set — there's no separate
/// "hasCompletedOnboarding" flag to drift out of sync with that.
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

/// Home is the Welcome "tap to begin" screen until the family creates their first goal,
/// then it becomes the Goals carousel. Assumption: once a family has at least one goal we
/// never show Welcome again, even if every goal is later completed.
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

// RootView picks its screen from the Keychain PIN, so these preview each branch directly.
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
