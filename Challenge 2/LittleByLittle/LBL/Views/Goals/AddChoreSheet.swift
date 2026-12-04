import SwiftUI
import SwiftData

/// Adds a chore to a goal that already exists. A parent types their PIN first, so a kid
/// can't add "Eat ice cream — $50" on their own.
struct AddChoreSheet: View {
    let goal: Goal
    /// Called after the chore is saved, with its name, so the caller can confirm it.
    var onAdded: (String) -> Void

    /// Skips the PIN step, for when the parent already entered it (editing the chores).
    init(goal: Goal, startsUnlocked: Bool = false, onAdded: @escaping (String) -> Void) {
        self.goal = goal
        self.onAdded = onAdded
        _isUnlocked = State(initialValue: startsUnlocked)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var isUnlocked = false
    @State private var title = ""
    @State private var priceText = ""
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case title, price }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespaces) }
    private var value: Decimal? { MoneyInput.parse(priceText) }
    private var canAdd: Bool { !trimmedTitle.isEmpty && (value ?? 0) > 0 }

    private var unusedIdeas: [String] {
        let taken = Set(goal.chores.map { $0.title.lowercased() })
        return ChoreIdeas.all.filter { !taken.contains($0.lowercased()) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isUnlocked {
                    choreForm
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    pinStep
                        .transition(.move(edge: .leading).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .navigationTitle("Add a chore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - Step 1: parent PIN

    private var pinStep: some View {
        ScrollingScreen {
            VStack(spacing: 22) {
                Spacer()
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.onAccent)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(DesignSystem.Colors.accentYellow))
                    .accessibilityHidden(true) // decorative

                VStack(spacing: 6) {
                    Text("Parents only")
                        .font(DesignSystem.Typography.headline(24))
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    Text("Enter your PIN to add a chore to \(goal.name).")
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                }

                PINEntryView(verify: PINStore.verify) {
                    withAnimation(.easeInOut(duration: 0.3)) { isUnlocked = true }
                }

                Spacer()
                Spacer()
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
    }

    // MARK: - Step 2: the chore

    private var choreForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    GoalArtwork(goal: goal)
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("New chore for")
                            .font(.caption)
                            .foregroundStyle(DesignSystem.Colors.secondaryText)
                        Text(goal.name)
                            .font(.headline)
                            .foregroundStyle(DesignSystem.Colors.navyText)
                    }
                }
                .accessibilityElement(children: .combine)

                field("Chore") {
                    TextField("e.g. Wash dishes", text: $title)
                        .focused($focusedField, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .price }
                }

                field("Pays") {
                    HStack(spacing: 4) {
                        Text("$").foregroundStyle(DesignSystem.Colors.secondaryText)
                        TextField("0", text: $priceText)
                            .accessibilityLabel("Pays, in dollars")
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .price)
                    }
                    .font(.title2.bold())
                }

                ideas
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Add chore", isEnabled: canAdd, action: addChore)
                .padding(.horizontal, DesignSystem.Metrics.screenPadding)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
        }
        .onAppear { focusedField = .title }
    }

    @ViewBuilder
    private var ideas: some View {
        if !unusedIdeas.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Ideas")
                    .font(.caption.bold())
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(unusedIdeas, id: \.self) { idea in
                            Button {
                                title = idea
                                focusedField = .price
                            } label: {
                                Label(idea, systemImage: "plus")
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

    private func field(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(DesignSystem.Colors.secondaryText)
            content()
                .padding(14)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
        }
    }

    private func addChore() {
        guard canAdd, let value else { return }
        // New chores go to the end of the list.
        let nextOrder = (goal.chores.map(\.sortOrder).max() ?? -1) + 1
        let chore = Chore(title: trimmedTitle, value: value, sortOrder: nextOrder, goal: goal)
        modelContext.insert(chore)
        if !goal.chores.contains(where: { $0.id == chore.id }) {
            goal.chores.append(chore)
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        onAdded(trimmedTitle)
        dismiss()
    }
}

#Preview {
    AddChoreSheet(goal: SampleData.populate(SampleData.container.mainContext), onAdded: { _ in })
        .modelContainer(SampleData.container)
}
