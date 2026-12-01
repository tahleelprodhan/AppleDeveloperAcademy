import SwiftUI
import PhotosUI

/// A chore being configured on screen 04, before the goal (and its real Chore models)
/// exist. Kept as a plain struct so nothing touches SwiftData until the PIN is confirmed
/// on screen 05.
private struct ChoreDraft: Identifiable {
    let id = UUID()
    var title: String
    var priceText: String
    var isSelected: Bool
    let isCustom: Bool

    static var starterChores: [ChoreDraft] {
        ["Wash dishes", "Take out trash", "Clean room", "Yard clean-up", "Clean bathroom", "Vacuum"]
            .map { ChoreDraft(title: $0, priceText: "", isSelected: false, isCustom: false) }
    }
}

/// Everything screen 05 needs to actually create the Goal and its Chores — a plain value
/// type so the goal-creation form can be filled out without writing to SwiftData until
/// the parent PIN confirms it on the next screen.
struct GoalDraft {
    var name: String
    var price: Decimal
    var photoData: Data?
    var chores: [(title: String, value: Decimal)]
}

/// Screen 04: choose a goal photo/name/price and pick which chores count toward it.
struct SelectChoresView: View {
    var onFinished: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var goalName = ""
    @State private var priceText = ""
    @State private var photoData: Data?
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var chores = ChoreDraft.starterChores
    @State private var newChoreTitle = ""
    @State private var showingPIN = false

    private var price: Decimal? { Decimal(string: priceText) }

    private var selectedChores: [(title: String, value: Decimal)] {
        chores.compactMap { draft in
            guard draft.isSelected, let value = Decimal(string: draft.priceText), value > 0 else { return nil }
            return (draft.title, value)
        }
    }

    private var isValid: Bool {
        !goalName.trimmingCharacters(in: .whitespaces).isEmpty
            && (price ?? 0) > 0
            && !selectedChores.isEmpty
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
            .padding(.bottom, 90)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Next", isEnabled: isValid) { showingPIN = true }
                .padding(.horizontal, DesignSystem.Metrics.screenPadding)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") { dismiss() }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showingPIN) {
            CreateGoalPINView(
                draft: GoalDraft(name: goalName, price: price ?? 0, photoData: photoData, chores: selectedChores),
                onFinished: onFinished
            )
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
                Text("Select chores")
                    .font(.headline)
                Spacer()
                Text("Price per chore")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach($chores) { $draft in
                choreRow($draft)
            }

            HStack {
                TextField("Add a chore", text: $newChoreTitle)
                    .padding(14)
                    .background(DesignSystem.Colors.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
                Button("Add more", action: addCustomChore)
                    .font(.subheadline.bold())
                    .disabled(newChoreTitle.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func choreRow(_ draft: Binding<ChoreDraft>) -> some View {
        HStack(spacing: 12) {
            Button {
                draft.wrappedValue.isSelected.toggle()
            } label: {
                Image(systemName: draft.wrappedValue.isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(draft.wrappedValue.isSelected ? DesignSystem.Colors.primaryBlue : .secondary)
                    .font(.title3)
            }
            .frame(width: DesignSystem.Metrics.minTapTarget, height: DesignSystem.Metrics.minTapTarget)
            .accessibilityLabel("\(draft.wrappedValue.title), \(draft.wrappedValue.isSelected ? "selected" : "not selected")")

            Text(draft.wrappedValue.title)
            Spacer()
            HStack(spacing: 2) {
                Text("$")
                TextField("0", text: draft.priceText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 44)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(DesignSystem.Colors.background)
            .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }

    private func addCustomChore() {
        let title = newChoreTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        chores.append(ChoreDraft(title: title, priceText: "", isSelected: true, isCustom: true))
        newChoreTitle = ""
    }
}

#Preview {
    NavigationStack {
        SelectChoresView(onFinished: {})
    }
}
