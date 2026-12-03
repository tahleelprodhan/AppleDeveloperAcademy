import SwiftUI
import SwiftData

/// First launch is a single step: set the parent PIN. The parent account is created
/// silently at the end (name, email and photo are optional and live in Account settings),
/// so a family can start in seconds.
struct OnboardingFlow: View {
    var onComplete: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var parents: [ParentAccount]

    var body: some View {
        NavigationStack {
            SetPINView(onComplete: finish)
        }
    }

    private func finish() {
        if parents.isEmpty {
            modelContext.insert(ParentAccount(name: "", email: ""))
        }
        onComplete()
    }
}
