import SwiftUI

/// "$X saved" with a progress bar, shown on the goals home and the chores screen.
struct GoalProgressBar: View {
    let goal: Goal

    private var savedText: String { CurrencyFormatter.string(from: goal.savedAmount) }
    private var priceText: String { CurrencyFormatter.string(from: goal.price) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Amounts sit above the bar, not at its ends, so it reads as a meter.
            // With "$0" and the price at the ends and a round knob, people took it
            // for a slider and tried to drag it.
            HStack(alignment: .firstTextBaseline) {
                Text("\(savedText) saved")
                    .font(.subheadline.bold())
                    .foregroundStyle(DesignSystem.Colors.navyText)
                Spacer(minLength: 8)
                Text("of \(priceText)")
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Colors.secondaryText)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(DesignSystem.Colors.cardBorder.opacity(0.5))
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(DesignSystem.Colors.primaryBlue)
                        .frame(width: goal.progress > 0 ? max(8, geometry.size.width * goal.progress) : 0)
                }
            }
            .frame(height: 12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(savedText) saved of \(priceText) goal, \(Int(goal.progress * 100)) percent")
    }
}

#Preview {
    GoalProgressBar(goal: SampleData.populate(SampleData.container.mainContext))
        .padding()
}
