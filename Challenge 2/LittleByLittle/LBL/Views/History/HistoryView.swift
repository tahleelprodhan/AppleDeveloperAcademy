import SwiftUI
import SwiftData

/// Every approved chore, grouped by month. The newest month is at the bottom and
/// starts open.
struct HistoryView: View {
    @Query(sort: \ChoreCompletion.approvedAt) private var completions: [ChoreCompletion]
    @Environment(\.dismiss) private var dismiss
    @State private var expandedMonth: Date?
    @State private var didSetInitialExpansion = false
    @State private var selectedCompletion: ChoreCompletion?

    private var monthGroups: [(month: Date, completions: [ChoreCompletion])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: completions) { completion in
            calendar.dateInterval(of: .month, for: completion.approvedAt)?.start ?? completion.approvedAt
        }
        return grouped.keys.sorted().map { key in
            (key, grouped[key, default: []].sorted { $0.approvedAt < $1.approvedAt })
        }
    }

    var body: some View {
        Group {
            if monthGroups.isEmpty {
                ContentUnavailableView(
                    "No history yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Every approved chore will show up here, grouped by month.")
                )
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(monthGroups, id: \.month) { group in
                            monthSection(group)
                        }
                    }
                    .padding(DesignSystem.Metrics.screenPadding)
                }
            }
        }
        // Fill the whole sheet; otherwise the background is only as wide as the content.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") { dismiss() }
            }
        }
        .sheet(item: $selectedCompletion) { completion in
            CompletionDetailsSheet(completion: completion)
        }
        .onAppear {
            guard !didSetInitialExpansion else { return }
            didSetInitialExpansion = true
            expandedMonth = monthGroups.last?.month
        }
    }

    private func monthSection(_ group: (month: Date, completions: [ChoreCompletion])) -> some View {
        let isExpanded = expandedMonth == group.month
        return VStack(spacing: 0) {
            Button {
                withAnimation { expandedMonth = isExpanded ? nil : group.month }
            } label: {
                HStack {
                    Image(systemName: "circle.circle")
                        .foregroundStyle(isExpanded ? .white : DesignSystem.Colors.primaryBlue)
                    Text(monthTitle(group.month))
                        .font(.headline)
                        .foregroundStyle(isExpanded ? .white : DesignSystem.Colors.navyText)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(isExpanded ? .white.opacity(0.8) : .secondary)
                }
                .padding(16)
            }
            .accessibilityLabel("\(monthTitle(group.month)), \(isExpanded ? "expanded" : "collapsed")")

            if isExpanded {
                VStack(spacing: 14) {
                    ForEach(group.completions) { completion in
                        Button { selectedCompletion = completion } label: { historyRow(completion) }
                            .buttonStyle(PressableStyle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .background(isExpanded ? DesignSystem.Colors.primaryBlue : DesignSystem.Colors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius)
                .stroke(DesignSystem.Colors.cardBorder, lineWidth: isExpanded ? 0 : 1)
        )
    }

    /// One approved chore. Tapping it shows the details and photo.
    private func historyRow(_ completion: ChoreCompletion) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(completion.choreTitle)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text("Completed \(completion.approvedAt.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
            Spacer()
            Text(CurrencyFormatter.string(from: completion.value))
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.accentYellow)
        }
        .contentShape(Rectangle())
    }

    private func monthTitle(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide).year())
    }
}

#Preview {
    NavigationStack { HistoryView() }
        .modelContainer(SampleData.container)
}
