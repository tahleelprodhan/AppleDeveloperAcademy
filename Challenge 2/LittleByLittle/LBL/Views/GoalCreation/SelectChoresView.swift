import SwiftUI
import SwiftData

/// Kept for compatibility with CreateGoalPINView preview.
struct GoalDraft {
    var name: String
    var price: Decimal
    var photoData: Data?
    var chores: [(title: String, value: Decimal)]
}

/// Step 3 of creating a goal: add chores whose values add up to the exact goal price,
/// then create the goal. Name, price and item come from the earlier steps via the draft.
struct SelectChoresView: View {
    @Bindable var draft: NewGoalDraft
    var onFinished: () -> Void

    @Environment(\.modelContext) private var modelContext

    @State private var newChoreTitle = ""
    @State private var newChorePriceText = ""
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case newTitle, newPrice }

    private static let suggestions = [
        "Wash dishes", "Clean room", "Take out trash", "Vacuum",
        "Fold laundry", "Walk the dog", "Water plants", "Yard clean-up"
    ]

    private var price: Decimal? { draft.price }

    private var choresTotal: Decimal {
        draft.chores.reduce(Decimal.zero) { sum, chore in
            let value = MoneyInput.parse(chore.priceText) ?? 0
            return sum + (value > 0 ? value : 0)
        }
    }

    private var validChores: [(title: String, value: Decimal)] {
        draft.chores.compactMap { chore in
            let title = chore.title.trimmingCharacters(in: .whitespaces)
            guard !title.isEmpty, let value = MoneyInput.parse(chore.priceText), value > 0 else { return nil }
            return (title, value)
        }
    }

    private var allChoresComplete: Bool {
        !draft.chores.isEmpty && validChores.count == draft.chores.count
    }

    private var matchesGoalAmount: Bool {
        guard let goalPrice = price, goalPrice > 0 else { return false }
        return choresTotal == goalPrice
    }

    private var isValid: Bool {
        draft.hasNameAndPrice && allChoresComplete && matchesGoalAmount
    }

    private var canAddMoreChores: Bool {
        guard let goalPrice = price, goalPrice > 0 else { return true }
        return choresTotal < goalPrice
    }

    private var unusedSuggestions: [String] {
        let taken = Set(draft.chores.map { $0.title.lowercased() })
        return Self.suggestions.filter { !taken.contains($0.lowercased()) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepHeader(
                    step: 3,
                    title: "Which chores earn it?",
                    subtitle: "Add chores until they add up to the price."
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
                tieOutBanner
                PrimaryButton(title: "Create Goal", isEnabled: isValid, action: createGoal)
            }
            .padding(.horizontal, DesignSystem.Metrics.screenPadding)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The goal being built, with how much of its price the chores cover so far.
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
                    ProgressView(value: min(1, NSDecimalNumber(decimal: choresTotal / goalPrice).doubleValue))
                        .tint(matchesGoalAmount ? DesignSystem.Colors.successGreen : DesignSystem.Colors.primaryBlue)
                    Text("\(CurrencyFormatter.string(from: choresTotal)) of \(CurrencyFormatter.string(from: goalPrice)) planned")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var tieOutBanner: some View {
        if let goalPrice = price, goalPrice > 0 {
            let difference = goalPrice - choresTotal
            HStack(spacing: 6) {
                if difference == 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(DesignSystem.Colors.successGreen)
                    Text("Chores total \(CurrencyFormatter.string(from: choresTotal)) — matches goal")
                        .foregroundStyle(DesignSystem.Colors.successGreen)
                } else if difference > 0 {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(DesignSystem.Colors.primaryBlue)
                    Text("Add \(CurrencyFormatter.string(from: difference)) more in chores")
                        .foregroundStyle(DesignSystem.Colors.navyText)
                } else {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(DesignSystem.Colors.dangerRed)
                    Text("\(CurrencyFormatter.string(from: -difference)) over the price — lower a chore")
                        .foregroundStyle(DesignSystem.Colors.dangerRed)
                }
            }
            .font(.caption.bold())
            .frame(maxWidth: .infinity, alignment: .leading)
        }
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
                    .foregroundStyle(.secondary)
            }

            ForEach($draft.chores) { $chore in
                choreRow($chore)
            }

            if canAddMoreChores {
                newChoreRow
                suggestionChips
            }
        }
    }

    private var newChoreRow: some View {
        HStack(spacing: 8) {
            TextField("Chore name", text: $newChoreTitle)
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
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .newPrice)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 48)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)
            .background(DesignSystem.Colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            Button("Add", action: addChore)
                .font(.subheadline.bold())
                .foregroundStyle(newChoreTitle.trimmingCharacters(in: .whitespaces).isEmpty ? .secondary : DesignSystem.Colors.primaryBlue)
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
                    .foregroundStyle(.secondary)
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
            }
        }
    }

    private func choreRow(_ chore: Binding<ChoreDraft>) -> some View {
        HStack(spacing: 10) {
            TextField("Chore name", text: chore.title)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            HStack(spacing: 2) {
                Text("$")
                TextField("0", text: chore.priceText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 48)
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
        focusedField = canAddMoreChores ? .newTitle : nil
    }

    private func createGoal() {
        guard let goalPrice = price, isValid else { return }
        let goal = Goal(
            name: draft.name.trimmingCharacters(in: .whitespaces),
            price: goalPrice,
            photo: draft.item == nil ? draft.photoData : nil,
            itemID: draft.item?.id
        )
        modelContext.insert(goal)
        for (index, chore) in validChores.enumerated() {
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
