import SwiftUI

/// The first step of getting a chore approved: the kid picks whether a parent is here
/// now (In person) or away (Send a photo).
struct ChooseMethodSheet: View {
    let chore: Chore
    /// A parent typed their PIN in person, so the chore is approved; close everything.
    /// Tells the caller whether this approval reached the goal.
    var onApproved: (Bool) -> Void
    /// A photo was uploaded for later review — close everything and show a toast.
    var onPhotoSubmitted: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingInPerson = false
    @State private var showingCamera = false

    var body: some View {
        ScrollingScreen {
            VStack(spacing: 24) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundStyle(DesignSystem.Colors.onAccent)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(DesignSystem.Colors.accentYellow))
                    .accessibilityHidden(true) // decorative

                VStack(spacing: 4) {
                    Text("Get it approved")
                        .font(DesignSystem.Typography.headline(24))
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    Text("Choose how a parent will check your chore")
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                }

                ChoreSummaryCard(chore: chore, caption: "Chore completed")

                VStack(spacing: 12) {
                    methodButton(
                        icon: "person.fill",
                        title: "In person",
                        subtitle: "A parent is here to enter their code"
                    ) { showingInPerson = true }

                    methodButton(
                        icon: "camera.fill",
                        title: "Send a photo",
                        subtitle: "A parent is away. Take a picture."
                    ) { showingCamera = true }
                }

                Button { dismiss() } label: { Text("Cancel").frame(minWidth: 88, minHeight: DesignSystem.Metrics.minTapTarget).contentShape(Rectangle()) }
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
                    .frame(minHeight: DesignSystem.Metrics.minTapTarget)
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showingInPerson) {
            InPersonPINSheet(chore: chore, onApproved: onApproved)
        }
        .fullScreenCover(isPresented: $showingCamera) {
            PhotoApprovalFlow(chore: chore, onSubmitted: onPhotoSubmitted, onCancel: { showingCamera = false })
        }
    }

    private func methodButton(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(DesignSystem.Colors.primaryBlue)
                    .frame(width: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(DesignSystem.Colors.navyText)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(DesignSystem.Colors.secondaryText)
                }
                Spacer()
            }
        }
        .cardStyle()
    }
}

/// The small card with the chore's name, a caption and its amount, used on the
/// approval screens.
struct ChoreSummaryCard: View {
    let chore: Chore
    var caption: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(chore.title)
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }
            Spacer()
            Text(CurrencyFormatter.string(from: chore.value))
                .font(.headline)
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
        }
        .cardStyle()
    }
}

#Preview {
    ChooseMethodSheet(chore: SampleData.populate(SampleData.container.mainContext).chores[0], onApproved: { _ in }, onPhotoSubmitted: {})
}
