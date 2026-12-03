import SwiftUI
import SwiftData

/// Not used by the app anymore: goals are now created without asking for the PIN.
/// It used to ask for the parent PIN before saving a goal and its chores.
struct CreateGoalPINView: View {
    let draft: GoalDraft
    var onFinished: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Text("Enter your personal code\nto create your goal")
                .font(DesignSystem.Typography.headline())
                .multilineTextAlignment(.center)
                .foregroundStyle(DesignSystem.Colors.navyText)

            PINEntryView(verify: PINStore.verify, onSuccess: createGoal)

            Spacer()

            PrimaryButton(title: "Create", isEnabled: false) {}
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(false)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") { dismiss() }
            }
        }
    }

    private func createGoal() {
        let goal = Goal(name: draft.name, price: draft.price, photo: draft.photoData)
        modelContext.insert(goal)
        for (index, chore) in draft.chores.enumerated() {
            let choreModel = Chore(title: chore.title, value: chore.value, sortOrder: index, goal: goal)
            modelContext.insert(choreModel)
            goal.chores.append(choreModel)
        }
        onFinished()
    }
}

#Preview {
    NavigationStack {
        CreateGoalPINView(
            draft: GoalDraft(name: "New bike", price: 300, photoData: nil, chores: [("Wash dishes", 10)]),
            onFinished: {}
        )
    }
    .modelContainer(SampleData.container)
}
