import SwiftUI

/// Every color, font style, and shared UI constant in the app lives here, matching the
/// mockups in LBL-HiFi-Sketch.pdf. Keeping it in one file means the whole look can be
/// re-themed without hunting through every screen.
enum DesignSystem {
    enum Colors {
        /// Dark Mode variants are chosen by eye to keep roughly the same contrast feel
        /// as the mockups, since the mockups themselves are Light Mode only.
        static let primaryBlue = Color(light: "#0A6CF5", dark: "#3B8DFF")
        static let accentYellow = Color(light: "#F9C80E", dark: "#F9C80E")
        static let background = Color(light: "#EEF4FF", dark: "#0B0F1A")
        static let navyText = Color(light: "#0F1B3D", dark: "#EAF0FF")
        static let successGreen = Color(light: "#2BA84A", dark: "#43C463")
        static let dangerRed = Color(light: "#D70015", dark: "#FF5C4D")
        static let cameraBackground = Color(hex: "#0E1320")
        static let cardBorder = Color(light: "#C9D7F2", dark: "#2A3550")
        static let cardBackground = Color(light: "#FFFFFF", dark: "#141B2E")
        /// The cardboard box shown before a goal is chosen.
        static let cardboard = Color(light: "#C8955C", dark: "#D2A169")
        /// Text on yellow buttons. Stays dark in Dark Mode, since the yellow doesn't change.
        static let onAccent = Color(hex: "#0F1B3D")
    }

    enum Metrics {
        static let cornerRadius: CGFloat = 16
        static let buttonHeight: CGFloat = 56
        static let minTapTarget: CGFloat = 44
        static let screenPadding: CGFloat = 20
    }

    enum Typography {
        static func headline(_ size: CGFloat = 28) -> Font {
            .system(size: size, weight: .bold, design: .default).width(.condensed)
        }

        static let body = Font.body
        static let caption = Font.callout
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }

    /// Picks a different hex depending on the active color scheme, so DesignSystem.Colors
    /// can declare both variants in one place instead of scattering `colorScheme` checks
    /// across every view.
    init(light: String, dark: String) {
        self = Color(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }
}
