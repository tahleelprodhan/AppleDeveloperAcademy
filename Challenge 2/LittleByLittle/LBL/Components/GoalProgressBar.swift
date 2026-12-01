import SwiftUI

/// The "$X saved" label + progress track with a yellow thumb, shown on the Goals and
/// Chores screens.
struct GoalProgressBar: View {
    let goal: Goal

    private var savedText: String { CurrencyFormatter.string(from: goal.savedAmount) }
    private var priceText: String { CurrencyFormatter.string(from: goal.price) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(savedText) saved")
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.navyText)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(DesignSystem.Colors.cardBorder.opacity(0.5))
                        .frame(height: 10)
                    Capsule()
                        .fill(DesignSystem.Colors.primaryBlue)
                        .frame(width: max(10, geometry.size.width * goal.progress), height: 10)
                    Circle()
                        .fill(DesignSystem.Colors.accentYellow)
                        .frame(width: 22, height: 22)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .offset(x: max(0, geometry.size.width * goal.progress - 11))
                }
            }
            .frame(height: 22)

            HStack {
                Text("$0")
                Spacer()
                Text(priceText)
            }
            .font(.caption)
            .foregroundStyle(DesignSystem.Colors.navyText.opacity(0.6))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(savedText) saved of \(priceText) goal, \(Int(goal.progress * 100)) percent")
    }
}

#Preview {
    GoalProgressBar(goal: SampleData.populate(SampleData.container.mainContext))
        .padding()
}
