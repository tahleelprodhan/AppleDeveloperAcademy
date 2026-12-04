import SwiftUI

/// The home screen before the family has a goal: a closed cardboard box. Tapping it
/// opens the flaps and starts creating the first goal. After that, RootView shows the
/// goals home instead.
struct WelcomeView: View {
    let parent: ParentAccount

    @State private var boxIsOpen = false
    @State private var showingCreateGoal = false
    @State private var showingSettings = false
    @State private var showingHistory = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollingScreen {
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
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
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
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HomeBackground())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            // Load the goal models while the parent looks at the box, so the one they pick
            // shows up instantly. Waits a moment so the box itself appears first.
            try? await Task.sleep(for: .milliseconds(600))
            await StageScene.preload(GoalItem.catalog)
        }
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

    /// Opens the flaps first, then slides up the goal picker once they've swung open, as if
    /// the next step came out of the box.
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
