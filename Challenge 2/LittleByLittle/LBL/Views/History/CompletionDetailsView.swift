import SwiftUI

/// Opened by tapping a done (green check) chore: every time it was approved, newest
/// first, with when the photo was sent and the photo itself.
struct ChoreCompletionsSheet: View {
    let chore: Chore

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let completions = ChoreRules.completions(of: chore)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if completions.isEmpty {
                        ContentUnavailableView("No approvals yet", systemImage: "checkmark.circle")
                    } else {
                        Text(completions.count == 1 ? "Done once" : "Done \(completions.count) times")
                            .font(.subheadline.bold())
                            .foregroundStyle(DesignSystem.Colors.secondaryText)
                        ForEach(completions) { completion in
                            CompletionCard(completion: completion)
                        }
                    }
                }
                .padding(DesignSystem.Metrics.screenPadding)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .navigationTitle(chore.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Opened by tapping a row in History: one approval with its photo.
struct CompletionDetailsSheet: View {
    let completion: ChoreCompletion

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                CompletionCard(completion: completion)
                    .padding(DesignSystem.Metrics.screenPadding)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .navigationTitle(completion.choreTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents(completion.photo == nil ? [.medium] : [.large])
    }
}

/// One approval: the date, how it was approved, the amount, and the photo if there was one.
struct CompletionCard: View {
    let completion: ChoreCompletion

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(completion.approvedAt.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Spacer()
                Text("+\(CurrencyFormatter.string(from: completion.value))")
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.successGreen)
            }

            VStack(alignment: .leading, spacing: 6) {
                if let submittedAt = completion.submittedAt {
                    detail("camera.fill", "Photo sent at \(time(submittedAt))")
                }
                detail(
                    "checkmark.seal.fill",
                    completion.wasApprovedInPerson
                        ? "Approved in person at \(time(completion.approvedAt))"
                        : "Approved at \(time(completion.approvedAt))"
                )
            }

            if let data = completion.photo, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel("Photo sent for \(completion.choreTitle)")
            } else if !completion.wasApprovedInPerson {
                Text("Photos are kept for \(ChoreRules.photoKeepDays) days.")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }
        }
        .cardStyle()
    }

    private func detail(_ symbol: String, _ text: String) -> some View {
        Label {
            Text(text).foregroundStyle(DesignSystem.Colors.navyText)
        } icon: {
            Image(systemName: symbol).foregroundStyle(DesignSystem.Colors.primaryBlue)
        }
        .font(.subheadline)
    }

    private func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}
