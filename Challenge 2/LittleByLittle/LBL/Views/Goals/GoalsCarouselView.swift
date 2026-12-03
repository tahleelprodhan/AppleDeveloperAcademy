import SwiftUI
import SwiftData

/// The home screen once the family has goals: the selected goal in 3D, how far along it
/// is, and one clear next step ("See chores"). The row at the bottom switches goals, and
/// its cardboard box starts a new one.
struct GoalsCarouselView: View {
    let parent: ParentAccount

    @Query(sort: \Goal.createdAt) private var goals: [Goal]
    @State private var selectedGoalID: UUID?
    @State private var openGoal: Goal?
    @State private var showingHistory = false
    @State private var showingSettings = false
    @State private var showingAddGoal = false

    private var currentGoal: Goal? {
        goals.first { $0.id == selectedGoalID } ?? goals.first
    }

    var body: some View {
        VStack(spacing: 0) {
            HomeHeader(title: "Goals", onHistory: { showingHistory = true }, onSettings: { showingSettings = true })

            if let goal = currentGoal {
                showcase(for: goal)
                    .frame(maxHeight: .infinity)
                details(for: goal)
                    .padding(.horizontal, DesignSystem.Metrics.screenPadding)
            }

            shelf
                .padding(.top, 18)
                .padding(.bottom, 8)
        }
        .background(HomeBackground())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(item: $openGoal) { goal in
            ChoresListView(goal: goal)
        }
        .task(id: goals.count) {
            // Load every goal's model up front, so switching goals on the shelf is instant.
            await StageScene.preload(goals.compactMap(\.item))
        }
        .onAppear {
            if selectedGoalID == nil { selectedGoalID = goals.first?.id }
            for goal in goals {
                ChoreRules.resetStaleApprovals(for: goal)
                ChoreRules.removeOldPhotos(for: goal)
            }
        }
        .onChange(of: goals.count) { oldCount, newCount in
            // Jump to a goal that was just created.
            if newCount > oldCount, let newest = goals.max(by: { $0.createdAt < $1.createdAt }) {
                withAnimation { selectedGoalID = newest.id }
            }
        }
        .sheet(isPresented: $showingHistory) {
            NavigationStack { HistoryView() }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack { AccountSettingsView(parent: parent) }
        }
        .sheet(isPresented: $showingAddGoal) {
            NewGoalFlow(onFinished: { showingAddGoal = false })
        }
    }

    // MARK: Showcase

    @ViewBuilder
    private func showcase(for goal: Goal) -> some View {
        if goal.item == nil, let photo = goal.photo, let image = PhotoCache.image(for: photo, key: goal.id.uuidString) {
            Button { openGoal = goal } label: {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 240, height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .shadow(color: .black.opacity(0.15), radius: 18, y: 10)
            }
            .buttonStyle(PressableStyle())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityLabel("\(goal.name). Opens chores.")
        } else {
            GoalStageView(
                subject: StageSubject(goal.item),
                accessibilityLabel: "\(goal.name). Opens chores.",
                isActive: !(showingHistory || showingSettings || showingAddGoal),
                onTap: { openGoal = goal }
            )
            .frame(minHeight: 220)
        }
    }

    private func details(for goal: Goal) -> some View {
        let waiting = goal.chores.filter { $0.status == .waitingForParent }.count
        let remaining = max(0, goal.price - goal.savedAmount)

        return VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(goal.name)
                    .font(DesignSystem.Typography.headline(30))
                    .foregroundStyle(DesignSystem.Colors.navyText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if goal.completedAt != nil {
                    Label("Goal reached!", systemImage: "star.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(DesignSystem.Colors.successGreen)
                } else {
                    Text("\(CurrencyFormatter.string(from: remaining)) to go")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            GoalProgressBar(goal: goal)

            if waiting > 0 {
                Button { openGoal = goal } label: {
                    Label(waiting == 1 ? "1 chore is waiting for a parent" : "\(waiting) chores are waiting for a parent",
                          systemImage: "clock.fill")
                        .font(.footnote.bold())
                        .foregroundStyle(DesignSystem.Colors.navyText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(DesignSystem.Colors.accentYellow.opacity(0.35), in: Capsule())
                }
            }

            PrimaryButton(title: "See chores") { openGoal = goal }
        }
        .animation(.snappy, value: goal.id)
    }

    // MARK: Shelf

    private var shelf: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(goals) { goal in
                    Button {
                        withAnimation(.snappy) { selectedGoalID = goal.id }
                    } label: {
                        GoalChip(goal: goal, isSelected: goal.id == currentGoal?.id)
                    }
                    .buttonStyle(PressableStyle())
                }

                Button { showingAddGoal = true } label: {
                    NewGoalChip()
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.horizontal, DesignSystem.Metrics.screenPadding)
            .padding(.vertical, 4)
        }
    }
}

/// One goal on the shelf: its picture inside a ring that fills as money is saved.
private struct GoalChip: View {
    let goal: Goal
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(DesignSystem.Colors.cardBackground)
                GoalArtwork(goal: goal)
                    .frame(width: 42, height: 42)
                    .clipShape(Circle())
                Circle()
                    .stroke(DesignSystem.Colors.cardBorder, lineWidth: 3)
                Circle()
                    .trim(from: 0, to: goal.progress)
                    .stroke(goal.completedAt != nil ? DesignSystem.Colors.successGreen : DesignSystem.Colors.primaryBlue,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 62, height: 62)
            .padding(3)
            .overlay(
                Circle().stroke(isSelected ? DesignSystem.Colors.accentYellow : .clear, lineWidth: 3)
            )

            Text(goal.name)
                .font(.caption.bold())
                .foregroundStyle(isSelected ? DesignSystem.Colors.navyText : .secondary)
                .lineLimit(1)
                .frame(width: 76)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(goal.name), \(Int(goal.progress * 100)) percent saved")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// The last spot on the shelf: a small cardboard box for adding another goal.
private struct NewGoalChip: View {
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .strokeBorder(DesignSystem.Colors.cardboard, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                Image(systemName: "shippingbox.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.cardboard)
            }
            .frame(width: 62, height: 62)
            .padding(3)

            Text("New goal")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .frame(width: 76)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("New goal")
    }
}

#Preview {
    NavigationStack {
        GoalsCarouselView(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
    }
    .modelContainer(SampleData.container)
}
