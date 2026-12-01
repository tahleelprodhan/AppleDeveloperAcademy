import SwiftUI

/// The white rounded card with a thin blue-gray border used for rows throughout the app.
struct CardBackground: ViewModifier {
    var borderColor: Color = DesignSystem.Colors.cardBorder

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(DesignSystem.Colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius)
                    .stroke(borderColor, lineWidth: 1.5)
            )
    }
}

extension View {
    func cardStyle(borderColor: Color = DesignSystem.Colors.cardBorder) -> some View {
        modifier(CardBackground(borderColor: borderColor))
    }
}
