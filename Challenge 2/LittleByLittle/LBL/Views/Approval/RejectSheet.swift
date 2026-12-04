import SwiftUI

/// Sends a chore back with an optional note for the kid. Opened from the "Reject" button
/// in ParentReviewView, after the parent has already entered their PIN.
struct RejectSheet: View {
    let chore: Chore
    var onRejected: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var note = ""

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().fill(DesignSystem.Colors.dangerRed.opacity(0.12)).frame(width: 64, height: 64)
                Image(systemName: "xmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
            }

            VStack(spacing: 4) {
                Text("Send it back?")
                    .font(DesignSystem.Typography.headline(22))
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text("\(chore.title) wasn't done properly")
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Note for your child")
                    .font(.caption.bold())
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
                TextField("Optional: what needs fixing?", text: $note, axis: .vertical)
                    .padding(14)
                    .background(DesignSystem.Colors.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.Colors.cardBorder, lineWidth: 1))
            }

            Text("This chore goes back to your child's list.")
                .font(.caption)
                .foregroundStyle(DesignSystem.Colors.secondaryText)

            DestructiveFilledButton(title: "Reject chore") {
                ChoreRules.reject(chore, note: note)
                onRejected()
            }

            Button { dismiss() } label: { Text("Cancel").frame(minWidth: 88, minHeight: DesignSystem.Metrics.minTapTarget).contentShape(Rectangle()) }
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
                .frame(minHeight: DesignSystem.Metrics.minTapTarget)
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    RejectSheet(chore: SampleData.populate(SampleData.container.mainContext).chores[0], onRejected: {})
}
