import SwiftUI

/// The top bar of both home screens: a title on the left, History and Account on the right.
struct HomeHeader: View {
    var title: String
    var onHistory: () -> Void
    var onSettings: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .font(DesignSystem.Typography.headline(28))
                .foregroundStyle(DesignSystem.Colors.navyText)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            iconButton("clock.arrow.circlepath", label: "History", action: onHistory)
            iconButton("person.crop.circle.fill", label: "Account settings", action: onSettings)
        }
        .padding(.horizontal, DesignSystem.Metrics.screenPadding)
        .padding(.top, 8)
    }

    private func iconButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
                .frame(width: DesignSystem.Metrics.minTapTarget, height: DesignSystem.Metrics.minTapTarget)
        }
        .accessibilityLabel(label)
    }
}

/// The app background with a soft pool of light where the 3D object sits, so it reads as
/// a little stage instead of floating on a flat color.
struct HomeBackground: View {
    var body: some View {
        DesignSystem.Colors.background
            .overlay {
                RadialGradient(
                    colors: [DesignSystem.Colors.cardBackground.opacity(0.9), DesignSystem.Colors.cardBackground.opacity(0)],
                    center: UnitPoint(x: 0.5, y: 0.36),
                    startRadius: 20,
                    endRadius: 300
                )
            }
            .ignoresSafeArea()
    }
}
