import SwiftUI

/// One reusable 4-digit PIN pad used everywhere the app asks for the parent PIN: Set PIN,
/// create-goal PIN, in-person approval, and parent review. Auto-submits on the 4th digit,
/// shakes and clears on a wrong PIN, and locks out for 30 seconds after 5 wrong tries so
/// a child can't just keep guessing. The PIN itself is never shown or logged — only dots.
struct PINEntryView: View {
    /// Returns true if `pin` is correct. The view owns all the shake/clear/lockout UI;
    /// callers only supply how to check a PIN.
    let verify: (String) -> Bool
    var onSuccess: () -> Void = {}
    /// Change this to clear the boxes for the next entry (e.g. "enter" → "confirm").
    /// Prefer it over `.id(...)`, which rebuilds the field and makes the keyboard bounce.
    var resetKey: Int = 0

    @State private var digits: [String] = ["", "", "", ""]
    @State private var shakeTrigger: CGFloat = 0
    @State private var wrongAttempts = 0
    @State private var lockedUntil: Date?
    @State private var now: Date = .now
    @FocusState private var isFocused: Bool

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var isLocked: Bool {
        guard let lockedUntil else { return false }
        return lockedUntil > now
    }

    private var secondsRemaining: Int {
        guard let lockedUntil else { return 0 }
        return max(0, Int(lockedUntil.timeIntervalSince(now).rounded(.up)))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                ForEach(0..<4, id: \.self) { index in
                    pinBox(filled: !digits[index].isEmpty)
                }
            }
            .modifier(ShakeEffect(animatableData: shakeTrigger))
            .background(hiddenTextField)
            .onTapGesture { isFocused = true }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Parent PIN, \(digits.filter { !$0.isEmpty }.count) of 4 digits entered")

            if isLocked {
                Text("Too many tries. Try again in \(secondsRemaining)s.")
                    .font(.footnote)
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
                    .transition(.opacity)
            }
        }
        .onAppear { isFocused = true }
        .onReceive(timer) { now = $0 }
        .onChange(of: resetKey) {
            digits = ["", "", "", ""]
            isFocused = true
        }
    }

    private func pinBox(filled: Bool) -> some View {
        RoundedRectangle(cornerRadius: 12)
            .stroke(DesignSystem.Colors.cardBorder, lineWidth: 2)
            .background(RoundedRectangle(cornerRadius: 12).fill(DesignSystem.Colors.cardBackground))
            .frame(width: 56, height: 56)
            .overlay {
                if filled {
                    Circle()
                        .fill(DesignSystem.Colors.navyText)
                        .frame(width: 14, height: 14)
                }
            }
    }

    private var hiddenTextField: some View {
        TextField("", text: Binding(get: { digits.joined() }, set: { handleInput($0) }))
            .keyboardType(.numberPad)
            .focused($isFocused)
            .disabled(isLocked)
            .opacity(0.01)
            .accessibilityHidden(true)
    }

    private func handleInput(_ newValue: String) {
        let capped = String(newValue.filter(\.isNumber).prefix(4))
        digits = capped.map(String.init) + Array(repeating: "", count: 4 - capped.count)
        if capped.count == 4 {
            submit(capped)
        }
    }

    private func submit(_ pin: String) {
        if verify(pin) {
            wrongAttempts = 0
            onSuccess()
        } else {
            wrongAttempts += 1
            withAnimation(.default) { shakeTrigger += 1 }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            digits = ["", "", "", ""]
            if wrongAttempts >= 5 {
                lockedUntil = Date().addingTimeInterval(30)
                wrongAttempts = 0
            }
        }
    }
}

/// A short side-to-side wiggle for a wrong PIN. Small enough that we don't gate it behind
/// Reduce Motion the way the full-screen confetti is gated.
private struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = 10 * sin(animatableData * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}

#Preview {
    PINEntryView(verify: { $0 == "1234" })
        .padding()
}
