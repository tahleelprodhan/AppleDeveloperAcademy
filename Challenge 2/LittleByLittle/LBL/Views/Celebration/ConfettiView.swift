import SwiftUI

/// A simple SwiftUI confetti animation — no packages. Skipped entirely under Reduce
/// Motion by the caller (CelebrationView).
struct ConfettiView: View {
    private let pieceCount = 50
    private let colors: [Color] = [
        DesignSystem.Colors.accentYellow,
        DesignSystem.Colors.successGreen,
        .white,
        DesignSystem.Colors.cardBorder
    ]

    @State private var animate = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(0..<pieceCount, id: \.self) { index in
                    ConfettiPiece(color: colors[index % colors.count])
                        .position(
                            x: CGFloat.random(in: 0...geometry.size.width),
                            y: animate ? geometry.size.height + 40 : -40
                        )
                        .animation(
                            .linear(duration: Double.random(in: 1.8...3.2))
                                .delay(Double.random(in: 0...0.8))
                                .repeatForever(autoreverses: false),
                            value: animate
                        )
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { animate = true }
    }
}

private struct ConfettiPiece: View {
    let color: Color
    @State private var rotation = Double.random(in: 0...360)

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(width: 8, height: 14)
            .rotationEffect(.degrees(rotation))
    }
}

#Preview {
    ConfettiView().background(DesignSystem.Colors.primaryBlue)
}
