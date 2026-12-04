import SwiftUI

/// All the app's colors, fonts and sizes in one place, so the look can be changed
/// without hunting through every screen.
enum DesignSystem {
    enum Colors {
        /// Each color has a light and a dark version, and most have stronger versions for
        /// when Increase Contrast is on (Settings > Accessibility > Display & Text Size).
        /// Text colors pass WCAG AA (4.5:1) on both the background and the cards, in light
        /// and Dark Mode. Check new colors before adding them.

        /// Blue for text, icons and outlines.
        static let primaryBlue = Color(light: "#0062E0", dark: "#3B8DFF", lightHigh: "#004BB5", darkHigh: "#6AA8FF")
        /// Blue behind white text (goal card, History, celebration). In Dark Mode the text
        /// blue is too bright for white text on it, so fills use a deeper blue.
        static let blueFill = Color(light: "#0062E0", dark: "#2563D9", lightHigh: "#004BB5", darkHigh: "#1F5FD0")
        static let accentYellow = Color(light: "#F9C80E", dark: "#F9C80E")
        static let background = Color(light: "#EEF4FF", dark: "#0B0F1A")
        static let navyText = Color(light: "#0F1B3D", dark: "#EAF0FF")
        /// Grey for less important text. Darker than iOS's own secondary grey, which is only
        /// about 3.3:1 on this background.
        static let secondaryText = Color(light: "#5B6478", dark: "#9AA3B8", lightHigh: "#3E465A", darkHigh: "#C3CAD9")
        static let successGreen = Color(light: "#1B7F38", dark: "#43C463", lightHigh: "#146B2E", darkHigh: "#5FD47B")
        static let dangerRed = Color(light: "#D70015", dark: "#FF5C4D", lightHigh: "#B00012", darkHigh: "#FF7A6E")
        /// Red behind white text (the Reject button).
        static let dangerFill = Color(light: "#D70015", dark: "#C8302A")
        static let cameraBackground = Color(hex: "#0E1320")
        static let cardBorder = Color(light: "#C9D7F2", dark: "#2A3550", lightHigh: "#6A7896", darkHigh: "#7380A0")
        static let cardBackground = Color(light: "#FFFFFF", dark: "#141B2E")
        /// The cardboard box shown before a goal is chosen.
        static let cardboard = Color(light: "#A8743D", dark: "#D2A169")
        /// Text on yellow buttons. Stays dark in Dark Mode, since the yellow doesn't change.
        static let onAccent = Color(hex: "#0F1B3D")
        /// A button that can't be pressed yet. Its text still passes 4.5:1, so it stays readable.
        static let disabledFill = Color(light: "#DCE5F5", dark: "#2A3550")
        static let disabledText = Color(light: "#4F586C", dark: "#9AA3B8", darkHigh: "#C3CAD9")
    }

    enum Metrics {
        static let cornerRadius: CGFloat = 16
        static let buttonHeight: CGFloat = 56
        static let minTapTarget: CGFloat = 44
        static let screenPadding: CGFloat = 20
    }

    enum Typography {
        /// The bold condensed titles. Each size maps to an iOS text style, so titles grow and
        /// shrink with the user's text size setting (Dynamic Type) instead of staying fixed.
        static func headline(_ size: CGFloat = 28) -> Font {
            let style: Font.TextStyle = switch size {
            case 34...: .largeTitle
            case 28..<34: .title
            case 22..<28: .title2
            default: .title3
            }
            return .system(style, design: .default, weight: .bold).width(.condensed)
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

    /// A color with one hex for Light Mode and one for Dark Mode, so each color is
    /// defined once instead of checking the color scheme in every view. The optional
    /// "High" hexes are used when Increase Contrast is on.
    init(light: String, dark: String, lightHigh: String? = nil, darkHigh: String? = nil) {
        self = Color(uiColor: UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            let isHighContrast = traits.accessibilityContrast == .high
            let hex = switch (isDark, isHighContrast) {
            case (false, false): light
            case (true, false): dark
            case (false, true): lightHigh ?? light
            case (true, true): darkHigh ?? dark
            }
            return UIColor(Color(hex: hex))
        })
    }
}

/// A screen whose content is centered when it fits, and scrolls when it doesn't (with very
/// large text sizes), so nothing gets cut off. Spacers inside still push content apart.
struct ScrollingScreen<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}
