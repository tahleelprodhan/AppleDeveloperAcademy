import SwiftUI

/// Home before the family has any goal: a closed cardboard box waiting to be opened.
/// Tapping it pops the flaps open and starts creating the first goal. Once a goal exists,
/// RootView shows GoalsCarouselView instead.
struct WelcomeView: View {
    let parent: ParentAccount

    @State private var boxIsOpen = false
    @State private var showingCreateGoal = false
    @State private var showingSettings = false
    @State private var showingHistory = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            HomeHeader(title: "Little by Little", onHistory: { showingHistory = true }, onSettings: { showingSettings = true })

            Spacer(minLength: 16)

            VStack(spacing: 8) {
                Text("What are you\nsaving for?")
                    .font(DesignSystem.Typography.headline(36))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text("Open the box to choose your goal.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, DesignSystem.Metrics.screenPadding)

            GoalStageView(
                subject: .box,
                isOpen: boxIsOpen,
                accessibilityLabel: "Cardboard box. Opens to choose a goal.",
                isActive: !(showingCreateGoal || showingSettings || showingHistory),
                onTap: openBox
            )
            .frame(height: 340)

            PrimaryButton(title: "Choose a goal", action: openBox)
                .padding(.horizontal, DesignSystem.Metrics.screenPadding)

            Spacer(minLength: 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HomeBackground())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingCreateGoal, onDismiss: { boxIsOpen = false }) {
            NewGoalFlow(onFinished: { showingCreateGoal = false })
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack { AccountSettingsView(parent: parent) }
        }
        .sheet(isPresented: $showingHistory) {
            NavigationStack { HistoryView() }
        }
    }

    /// Open the flaps first, then slide the goal picker up once they've had a moment to
    /// swing — the box "contains" the next step.
    private func openBox() {
        guard !boxIsOpen else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        boxIsOpen = true
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 550))
            showingCreateGoal = true
        }
    }
}

#Preview {
    NavigationStack {
        WelcomeView(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
    }
    .modelContainer(SampleData.container)
}
