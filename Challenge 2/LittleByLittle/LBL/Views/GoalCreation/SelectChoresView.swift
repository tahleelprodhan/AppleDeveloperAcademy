import SwiftUI
import SwiftData

/// Only used by the preview of CreateGoalPINView, which the app no longer shows.
struct GoalDraft {
    var name: String
    var price: Decimal
    var photoData: Data?
    var chores: [(title: String, value: Decimal)]
}

/// One-tap chore ideas, used when creating a goal and when adding a chore later.
enum ChoreIdeas {
    static let all = [
        "Wash dishes", "Clean room", "Take out trash", "Vacuum",
        "Fold laundry", "Walk the dog", "Water plants", "Yard clean-up"
    ]
}

/// Step 3 of creating a goal: add the chores that earn money for it, then create it.
/// Chores reset every day and can be done again, so they don't need to add up to the
/// price. The screen shows how many days the goal takes if every chore is done daily.
struct SelectChoresView: View {
    @Bindable var draft: NewGoalDraft
    var onFinished: () -> Void

    @Environment(\.modelContext) private var modelContext

    @State private var newChoreTitle = ""
    @State private var newChorePriceText = ""
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case newTitle, newPrice }

    private var price: Decimal? { draft.price }

    private var unusedSuggestions: [String] {
        let taken = Set(draft.chores.map { $0.title.lowercased() })
        return ChoreIdeas.all.filter { !taken.contains($0.lowercased()) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepHeader(
                    step: 3,
                    title: "Which chores earn it?",
                    subtitle: "Chores can be done again every day, so a few is enough to start."
                )

                goalSummary
                choreSection
            }
            .padding(DesignSystem.Metrics.screenPadding)
            .padding(.bottom, 140)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                planBanner
                PrimaryButton(title: "Create Goal", isEnabled: draft.canCreate, action: createGoal)
            }
            .padding(.horizontal, DesignSystem.Metrics.screenPadding)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The goal being made: its picture, name and price.
    private var goalSummary: some View {
        HStack(spacing: 14) {
            GoalArtwork(item: draft.item, photo: draft.item == nil ? draft.photoData : nil)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 6) {
                Text(draft.name)
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                if let goalPrice = price, goalPrice > 0 {
                    Text("Goal: \(CurrencyFormatter.string(from: goalPrice))")
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                }
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    /// What the chores earn in one go, and how long the goal takes at that pace.
    @ViewBuilder
    private var planBanner: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if draft.chores.isEmpty {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
                Text("Add at least one chore to create the goal.")
                    .foregroundStyle(DesignSystem.Colors.navyText)
            } else if !draft.allChoresComplete {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
                Text("Give every chore a name and an amount.")
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
            } else if let days = draft.daysAtFullPace, let goalPrice = price {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(DesignSystem.Colors.successGreen)
                Text(days <= 1
                     ? "Doing every chore once earns \(CurrencyFormatter.string(from: draft.oneRoundTotal)) — enough for the goal."
                     : "Doing every chore once earns \(CurrencyFormatter.string(from: draft.oneRoundTotal)). At that pace: about \(days) days to \(CurrencyFormatter.string(from: goalPrice)).")
                    .foregroundStyle(DesignSystem.Colors.navyText)
            }
        }
        .font(.caption.bold())
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var choreSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Chores")
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Spacer()
                Text("Pays")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }

            ForEach($draft.chores) { $chore in
                choreRow($chore)
            }

            newChoreRow
            suggestionChips
        }
    }

    private var newChoreRow: some View {
        HStack(spacing: 8) {
            TextField("Chore name", text: $newChoreTitle)
                .accessibilityLabel("New chore name")
                .focused($focusedField, equals: .newTitle)
                .submitLabel(.next)
                .onSubmit { focusedField = .newPrice }
                .padding(14)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            HStack(spacing: 2) {
                Text("$")
                TextField("0", text: $newChorePriceText)
                    .accessibilityLabel("New chore pays, in dollars")
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .newPrice)
                    .multilineTextAlignment(.trailing)
                    .frame(minWidth: 48)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)
            .background(DesignSystem.Colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            Button("Add", action: addChore)
                .font(.subheadline.bold())
                .foregroundStyle(newChoreTitle.trimmingCharacters(in: .whitespaces).isEmpty ? DesignSystem.Colors.secondaryText : DesignSystem.Colors.primaryBlue)
                .disabled(newChoreTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                .frame(minWidth: DesignSystem.Metrics.minTapTarget, minHeight: DesignSystem.Metrics.minTapTarget)
        }
    }

    /// One-tap ideas, so nobody has to type "Wash dishes" for the hundredth time.
    @ViewBuilder
    private var suggestionChips: some View {
        if !unusedSuggestions.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Ideas")
                    .font(.caption.bold())
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(unusedSuggestions, id: \.self) { suggestion in
                            Button {
                                newChoreTitle = suggestion
                                focusedField = .newPrice
                            } label: {
                                Label(suggestion, systemImage: "plus")
                                    .font(.subheadline)
                                    .foregroundStyle(DesignSystem.Colors.navyText)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(DesignSystem.Colors.cardBackground, in: Capsule())
                                    .overlay(Capsule().stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
                .scrollClipDisabled()
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Chore ideas")
            }
        }
    }

    private func choreRow(_ chore: Binding<ChoreDraft>) -> some View {
        HStack(spacing: 10) {
            TextField("Chore name", text: chore.title)
                .accessibilityLabel("Chore name")
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            HStack(spacing: 2) {
                Text("$")
                TextField("0", text: chore.priceText)
                    .accessibilityLabel("\(chore.wrappedValue.title) pays, in dollars")
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(minWidth: 48)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(DesignSystem.Colors.cardBackground)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            Button(role: .destructive) {
                withAnimation { draft.chores.removeAll { $0.id == chore.wrappedValue.id } }
            } label: {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
                    .font(.title3)
            }
            .frame(width: DesignSystem.Metrics.minTapTarget, height: DesignSystem.Metrics.minTapTarget)
            .accessibilityLabel("Remove \(chore.wrappedValue.title)")
        }
    }

    private func addChore() {
        let title = newChoreTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        withAnimation {
            draft.chores.append(ChoreDraft(title: title, priceText: newChorePriceText.trimmingCharacters(in: .whitespaces)))
        }
        newChoreTitle = ""
        newChorePriceText = ""
        focusedField = .newTitle
    }

    private func createGoal() {
        guard let goalPrice = price, draft.canCreate else { return }
        let goal = Goal(
            name: draft.name.trimmingCharacters(in: .whitespaces),
            price: goalPrice,
            photo: draft.item == nil ? draft.photoData : nil,
            itemID: draft.item?.id
        )
        modelContext.insert(goal)
        for (index, chore) in draft.validChores.enumerated() {
            let choreModel = Chore(title: chore.title, value: chore.value, sortOrder: index, goal: goal)
            modelContext.insert(choreModel)
            if !goal.chores.contains(where: { $0.id == choreModel.id }) {
                goal.chores.append(choreModel)
            }
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        onFinished()
    }
}

#Preview {
    let draft = NewGoalDraft()
    draft.choose(GoalItem.catalog.first)
    if draft.name.isEmpty {
        draft.name = "New bike"
        draft.priceText = "300"
    }
    return NavigationStack {
        SelectChoresView(draft: draft, onFinished: {})
    }
    .modelContainer(SampleData.container)
}
