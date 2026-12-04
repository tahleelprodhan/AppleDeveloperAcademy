import SwiftUI
import PhotosUI

/// A chore being set up before the goal is created.
struct ChoreDraft: Identifiable {
    let id = UUID()
    var title: String
    var priceText: String
}

/// Everything typed during goal creation. Shared by all three steps, so going Back never
/// loses what was already entered.
@MainActor
@Observable
final class NewGoalDraft {
    private(set) var item: GoalItem?
    var name = ""
    var priceText = ""
    /// Only used for "Something else" goals; catalog items show their 3D model instead.
    var photoData: Data?
    var chores: [ChoreDraft] = []

    var price: Decimal? { MoneyInput.parse(priceText) }

    var hasNameAndPrice: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && (price ?? 0) > 0
    }

    /// True once there's something worth confirming before throwing it away.
    var hasProgress: Bool { !chores.isEmpty }

    /// Chores with a name and a value above zero.
    var validChores: [(title: String, value: Decimal)] {
        chores.compactMap { chore in
            let title = chore.title.trimmingCharacters(in: .whitespaces)
            guard !title.isEmpty, let value = MoneyInput.parse(chore.priceText), value > 0 else { return nil }
            return (title, value)
        }
    }

    /// At least one chore, and every chore on the list has a name and a price.
    var allChoresComplete: Bool {
        !chores.isEmpty && validChores.count == chores.count
    }

    /// Chores don't have to add up to the price: each one can be done again every day
    /// (see ChoreRules.resetStaleApprovals), so a few small chores can pay for a big goal.
    var canCreate: Bool { hasNameAndPrice && allChoresComplete }

    /// What doing every chore once pays.
    var oneRoundTotal: Decimal {
        validChores.reduce(Decimal.zero) { $0 + $1.value }
    }

    /// How many days the goal takes if every chore is done once a day, the fastest
    /// possible pace. Nil until there's a price and at least one chore with an amount.
    var daysAtFullPace: Int? {
        guard let price, price > 0, oneRoundTotal > 0 else { return nil }
        var days = price / oneRoundTotal
        var rounded = Decimal()
        NSDecimalRound(&rounded, &days, 0, .up)
        return NSDecimalNumber(decimal: rounded).intValue
    }

    func choose(_ newItem: GoalItem?) {
        // Picking the same thing again (after going Back) keeps the parent's edits.
        guard newItem != item || name.isEmpty else { return }
        item = newItem
        name = newItem?.goalName ?? ""
        priceText = newItem.map { String($0.suggestedPrice) } ?? ""
        photoData = nil
    }
}

enum MoneyInput {
    /// Accepts "300", "$300", "1,200" and "12.50".
    static func parse(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty else { return nil }
        return Decimal(string: cleaned)
    }
}

/// Creating a goal, in three short steps: pick what it is, set its name and price, then
/// add the chores that pay for it.
struct NewGoalFlow: View {
    /// Called once the goal has been saved.
    var onFinished: () -> Void

    private enum Step: Hashable { case details, chores }

    @Environment(\.dismiss) private var dismiss
    @State private var draft = NewGoalDraft()
    @State private var path: [Step] = []
    @State private var confirmingDiscard = false

    var body: some View {
        NavigationStack(path: $path) {
            PickGoalItemView(draft: draft) { path.append(.details) }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: cancel)
                    }
                }
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .details:
                        GoalDetailsView(draft: draft) { path.append(.chores) }
                    case .chores:
                        SelectChoresView(draft: draft, onFinished: onFinished)
                    }
                }
        }
        .interactiveDismissDisabled(draft.hasProgress)
        .confirmationDialog("Discard this goal?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
    }

    private func cancel() {
        if draft.hasProgress { confirmingDiscard = true } else { dismiss() }
    }
}

/// "Step 1 of 3" plus a title, used at the top of each creation step.
struct StepHeader: View {
    let step: Int
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("STEP \(step) OF 3")
                .font(.caption.bold())
                .tracking(0.8)
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
            Text(title)
                .font(DesignSystem.Typography.headline(30))
                .foregroundStyle(DesignSystem.Colors.navyText)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Step 1

/// Step 1: a grid of things to save for, each with its picture, plus "Something else"
/// for anything not in the list.
struct PickGoalItemView: View {
    let draft: NewGoalDraft
    var onNext: () -> Void

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                StepHeader(step: 1, title: "What are you saving for?")

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(GoalItem.catalog) { item in
                        tile(title: item.name, isSelected: draft.item == item) {
                            GoalArtwork(item: item)
                        } action: {
                            draft.choose(item)
                            onNext()
                        }
                    }
                    tile(title: "Something else", isSelected: false) {
                        GoalArtwork(item: nil)
                            .padding(12)
                    } action: {
                        draft.choose(nil)
                        onNext()
                    }
                }
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        // Usually already done from the box screen; this covers adding a second goal.
        .task { await StageScene.preload(GoalItem.catalog) }
    }

    private func tile(
        title: String,
        isSelected: Bool,
        @ViewBuilder artwork: () -> some View,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                artwork()
                    .frame(height: 104)
                    .frame(maxWidth: .infinity)
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.navyText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 12)
            .background(DesignSystem.Colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(isSelected ? DesignSystem.Colors.primaryBlue : DesignSystem.Colors.cardBorder,
                            lineWidth: isSelected ? 2.5 : 1)
            )
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(title)
    }
}

// MARK: - Step 2

/// Step 2: the chosen item in 3D, with its name and price prefilled and editable.
/// "Something else" shows the cardboard box and lets the parent add their own photo.
struct GoalDetailsView: View {
    @Bindable var draft: NewGoalDraft
    var onNext: () -> Void

    private enum Field { case name, price }

    @FocusState private var focusedField: Field?
    @State private var photoPickerItem: PhotosPickerItem?

    private var isCustom: Bool { draft.item == nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                StepHeader(
                    step: 2,
                    title: isCustom ? "Tell us about it" : "How much is it?",
                    subtitle: isCustom ? "Give it a name and a price." : "Change the name or price if you like."
                )

                showcase

                VStack(alignment: .leading, spacing: 16) {
                    field("Goal name") {
                        TextField(isCustom ? "What is it?" : "Goal name", text: $draft.name)
                            .focused($focusedField, equals: .name)
                            .submitLabel(.next)
                            .onSubmit { focusedField = .price }
                    }
                    field("Price") {
                        HStack(spacing: 4) {
                            Text("$").foregroundStyle(DesignSystem.Colors.secondaryText)
                            TextField("0", text: $draft.priceText)
                                .accessibilityLabel("Price, in dollars")
                                .keyboardType(.decimalPad)
                                .focused($focusedField, equals: .price)
                        }
                        .font(.title2.bold())
                    }
                }
            }
            .padding(DesignSystem.Metrics.screenPadding)
            .padding(.bottom, 100)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Next: add chores", isEnabled: draft.hasNameAndPrice) {
                focusedField = nil
                onNext()
            }
            .padding(.horizontal, DesignSystem.Metrics.screenPadding)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
        }
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: photoPickerItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    draft.photoData = ImageCompression.jpegData(from: image)
                }
            }
        }
    }

    @ViewBuilder
    private var showcase: some View {
        if isCustom, let photo = draft.photoData, let image = UIImage(data: photo) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(height: 240)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(alignment: .bottomTrailing) { photoButton(title: "Change photo").padding(12) }
        } else {
            GoalStageView(
                subject: StageSubject(draft.item),
                accessibilityLabel: draft.item.map { "3D \($0.name)" } ?? "Cardboard box"
            )
            .frame(height: 250)
            .overlay(alignment: .bottom) {
                if isCustom {
                    photoButton(title: "Add a photo")
                } else {
                    Label("Drag to spin", systemImage: "hand.draw")
                        .font(.caption)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                }
            }
        }
    }

    private func photoButton(title: String) -> some View {
        PhotosPicker(selection: $photoPickerItem, matching: .images) {
            Label(title, systemImage: "photo")
                .font(.subheadline.bold())
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.thinMaterial, in: Capsule())
        }
    }

    private func field(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(DesignSystem.Colors.secondaryText)
            content()
                .padding(14)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
        }
    }
}

#Preview("New goal") {
    NewGoalFlow(onFinished: {})
        .modelContainer(SampleData.container)
}
