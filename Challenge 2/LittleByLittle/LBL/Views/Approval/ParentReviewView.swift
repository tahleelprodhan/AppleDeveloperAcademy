import SwiftUI
import SwiftData

/// Screen 13: a parent reviews a submitted photo and either approves it (requires the
/// PIN) or rejects it (also requires the PIN first, then an optional note via
/// RejectSheet).
struct ParentReviewView: View {
    let chore: Chore
    /// Passes whether this approval just reached the goal.
    var onApproved: (Bool) -> Void
    var onRejected: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var showingReject = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                photo
                ChoreSummaryCard(chore: chore, caption: "Added to \(chore.goal?.name ?? "goal")")

                Text("Enter personal code to approve")
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.navyText)

                PINEntryView(verify: PINStore.verify, onSuccess: approve)

                PrimaryButton(title: "Approve", isEnabled: false) {}
                DestructiveButton(title: "Reject") { showingReject = true }
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationTitle("Review chore")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") { dismiss() }
            }
        }
        .sheet(isPresented: $showingReject) {
            RejectSheet(chore: chore, onRejected: {
                showingReject = false
                onRejected()
            })
        }
    }

    private var photo: some View {
        ZStack(alignment: .topLeading) {
            if let data = chore.pendingPhoto, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Rectangle()
                    .fill(DesignSystem.Colors.cameraBackground)
                    .frame(height: 220)
                    .overlay(Image(systemName: "photo").foregroundStyle(.white.opacity(0.6)))
            }

            if let submittedAt = chore.submittedAt {
                Text("Sent \(submittedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption.bold())
                    .foregroundStyle(DesignSystem.Colors.navyText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(DesignSystem.Colors.accentYellow)
                    .clipShape(Capsule())
                    .padding(10)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))
    }

    private func approve() {
        let reachedGoal = ChoreRules.approve(chore, in: modelContext)
        onApproved(reachedGoal)
    }
}

#Preview {
    NavigationStack {
        ParentReviewView(
            chore: SampleData.populate(SampleData.container.mainContext).chores[4],
            onApproved: { _ in },
            onRejected: {}
        )
    }
    .modelContainer(SampleData.container)
}
