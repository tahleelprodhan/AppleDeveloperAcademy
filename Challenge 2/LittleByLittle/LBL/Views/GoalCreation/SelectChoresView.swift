import SwiftUI
import SwiftData
import PhotosUI

/// A chore being configured on screen 04 before the goal is created.
private struct ChoreDraft: Identifiable {
    let id = UUID()
    var title: String
    var priceText: String
}

/// Kept for compatibility with CreateGoalPINView preview.
struct GoalDraft {
    var name: String
    var price: Decimal
    var photoData: Data?
    var chores: [(title: String, value: Decimal)]
}

/// Screen 04: choose a goal photo/name/price and enter chores whose values add up to
/// the exact goal amount. Creates the goal directly without asking for a PIN again.
struct SelectChoresView: View {
    var onFinished: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var goalName = ""
    @State private var priceText = ""
    @State private var photoData: Data?
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var chores: [ChoreDraft] = []
    @State private var newChoreTitle = ""
    @State private var newChorePriceText = ""

    private var price: Decimal? { parseAmount(priceText) }

    private var choresTotal: Decimal {
        chores.reduce(Decimal.zero) { sum, draft in
            let value = parseAmount(draft.priceText) ?? 0
            return sum + (value > 0 ? value : 0)
        }
    }

    private var validChores: [(title: String, value: Decimal)] {
        chores.compactMap { draft in
            let title = draft.title.trimmingCharacters(in: .whitespaces)
            guard !title.isEmpty, let value = parseAmount(draft.priceText), value > 0 else { return nil }
            return (title, value)
        }
    }

    private var allChoresComplete: Bool {
        !chores.isEmpty && validChores.count == chores.count
    }

    private var matchesGoalAmount: Bool {
        guard let goalPrice = price, goalPrice > 0 else { return false }
        return choresTotal == goalPrice
    }

    private var isValid: Bool {
        !goalName.trimmingCharacters(in: .whitespaces).isEmpty
            && allChoresComplete
            && matchesGoalAmount
    }

    private var hasUntiedChores: Bool {
        !chores.isEmpty && !matchesGoalAmount
    }

    private var canAddMoreChores: Bool {
        guard let goalPrice = price, goalPrice > 0 else { return true }
        return choresTotal < goalPrice
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                photoBanner

                VStack(alignment: .leading, spacing: 16) {
                    field(title: "Goal name") {
                        TextField("New bike", text: $goalName)
                    }
                    field(title: "Price") {
                        TextField("$300", text: $priceText)
                            .keyboardType(.decimalPad)
                    }
                }

                choreSection
            }
            .padding(DesignSystem.Metrics.screenPadding)
            .padding(.bottom, 120)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .interactiveDismissDisabled(hasUntiedChores)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                tieOutBanner
                PrimaryButton(title: "Create Goal", isEnabled: isValid, action: createGoal)
            }
            .padding(.horizontal, DesignSystem.Metrics.screenPadding)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") { dismiss() }
                    .disabled(hasUntiedChores)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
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
                    Text("Total \(CurrencyFormatter.string(from: choresTotal)) of \(CurrencyFormatter.string(from: goalPrice)) — add \(CurrencyFormatter.string(from: difference)) more")
                        .foregroundStyle(DesignSystem.Colors.navyText)
                } else {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(DesignSystem.Colors.dangerRed)
                    Text("Total \(CurrencyFormatter.string(from: choresTotal)) of \(CurrencyFormatter.string(from: goalPrice)) — \(CurrencyFormatter.string(from: -difference)) over")
                        .foregroundStyle(DesignSystem.Colors.dangerRed)
                }
            }
            .font(.caption.bold())
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("Enter a goal price and add chores that equal it exactly.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var photoBanner: some View {
        PhotosPicker(selection: $photoPickerItem, matching: .images) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius)
                    .fill(DesignSystem.Colors.primaryBlue)
                if let photoData, let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus")
                            .font(.title)
                        Text("Add goal photo")
                            .font(.subheadline.bold())
                    }
                    .foregroundStyle(.white)
                }
            }
            .frame(height: 160)
            .clipped()
        }
        .onChange(of: photoPickerItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    photoData = ImageCompression.jpegData(from: uiImage)
                }
            }
        }
        .accessibilityLabel("Add goal photo")
    }

    private func field(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            content()
                .padding(14)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
        }
    }

    private var choreSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Chores")
                    .font(.headline)
                Spacer()
                Text("Amount")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if chores.isEmpty {
                Text("No chores added yet. Add chores below until they equal the goal price.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            }

            ForEach($chores) { $draft in
                choreRow($draft)
            }

            if canAddMoreChores {
                HStack(spacing: 8) {
                    TextField("Chore name", text: $newChoreTitle)
                        .padding(14)
                        .background(DesignSystem.Colors.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

                    HStack(spacing: 2) {
                        Text("$")
                        TextField("0", text: $newChorePriceText)
                            .keyboardType(.decimalPad)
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
                }
            }
        }
    }

    private func choreRow(_ draft: Binding<ChoreDraft>) -> some View {
        HStack(spacing: 10) {
            TextField("Chore name", text: draft.title)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(DesignSystem.Colors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))

            HStack(spacing: 2) {
                Text("$")
                TextField("0", text: draft.priceText)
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
                chores.removeAll { $0.id == draft.wrappedValue.id }
            } label: {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
                    .font(.title3)
            }
            .frame(width: DesignSystem.Metrics.minTapTarget, height: DesignSystem.Metrics.minTapTarget)
            .accessibilityLabel("Remove \(draft.wrappedValue.title)")
        }
    }

    private func addChore() {
        let title = newChoreTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let priceInput = newChorePriceText.trimmingCharacters(in: .whitespaces)
        chores.append(ChoreDraft(title: title, priceText: priceInput))
        newChoreTitle = ""
        newChorePriceText = ""
    }

    private func createGoal() {
        guard let goalPrice = price, isValid else { return }
        let goal = Goal(
            name: goalName.trimmingCharacters(in: .whitespaces),
            price: goalPrice,
            photo: photoData
        )
        modelContext.insert(goal)
        for (index, chore) in validChores.enumerated() {
            let choreModel = Chore(title: chore.title, value: chore.value, sortOrder: index, goal: goal)
            modelContext.insert(choreModel)
            if !goal.chores.contains(where: { $0.id == choreModel.id }) {
                goal.chores.append(choreModel)
            }
        }
        onFinished()
    }

    private func parseAmount(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty else { return nil }
        return Decimal(string: cleaned)
    }
}

#Preview {
    NavigationStack {
        SelectChoresView(onFinished: {})
    }
    .modelContainer(SampleData.container)
}
