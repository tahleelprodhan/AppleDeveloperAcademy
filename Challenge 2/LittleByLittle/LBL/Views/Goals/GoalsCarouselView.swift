import SwiftUI
import SwiftData

/// Screen 06: a paged carousel of every goal the family has created, with a progress bar
/// for whichever page is centered.
struct GoalsCarouselView: View {
    let parent: ParentAccount

    @Query(sort: \Goal.createdAt) private var goals: [Goal]
    @State private var selectedGoalID: UUID?
    @State private var showingHistory = false
    @State private var showingSettings = false
    @State private var showingAddGoal = false

    private var currentGoal: Goal? {
        goals.first { $0.id == selectedGoalID } ?? goals.first
    }

    var body: some View {
        VStack(spacing: 20) {
            header

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 14) {
                    ForEach(goals) { goal in
                        NavigationLink {
                            ChoresListView(goal: goal)
                        } label: {
                            GoalCardView(goal: goal)
                        }
                        .buttonStyle(.plain)
                        .containerRelativeFrame(.horizontal)
                        .id(goal.id)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, goals.count > 1 ? 36 : 24, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $selectedGoalID)
            .frame(height: 290)

            if goals.count > 1 {
                HStack(spacing: 8) {
                    ForEach(goals) { goal in
                        Circle()
                            .fill(goal.id == currentGoal?.id ? DesignSystem.Colors.primaryBlue : DesignSystem.Colors.cardBorder)
                            .frame(width: 8, height: 8)
                    }
                }
                .accessibilityHidden(true)
            }

            if let goal = currentGoal {
                VStack(spacing: 16) {
                    Text(goal.name)
                        .font(DesignSystem.Typography.headline(24))
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    GoalProgressBar(goal: goal)
                        .padding(.horizontal, DesignSystem.Metrics.screenPadding)
                }
            }

            Button("View history") { showingHistory = true }
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
                .frame(minHeight: DesignSystem.Metrics.minTapTarget)

            Spacer()
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .onAppear {
            if selectedGoalID == nil { selectedGoalID = goals.first?.id }
            for goal in goals { ChoreRules.resetStaleApprovals(for: goal) }
        }
        .sheet(isPresented: $showingHistory) {
            NavigationStack { HistoryView() }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack { AccountSettingsView(parent: parent) }
        }
        .sheet(isPresented: $showingAddGoal) {
            NavigationStack { SelectChoresView(onFinished: { showingAddGoal = false }) }
        }
    }

    private var header: some View {
        HStack {
            Text("Goals")
                .font(DesignSystem.Typography.headline(28))
                .foregroundStyle(DesignSystem.Colors.navyText)
            Spacer()
            Button { showingAddGoal = true } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.accentYellow)
            }
            .accessibilityLabel("Add another goal")
            Button { showingSettings = true } label: {
                Image(systemName: "person.crop.circle.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
            }
            .accessibilityLabel("Account settings")
        }
        .padding(.horizontal, DesignSystem.Metrics.screenPadding)
        .padding(.top, 8)
    }
}

#Preview {
    NavigationStack {
        GoalsCarouselView(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
    }
    .modelContainer(SampleData.container)
}
