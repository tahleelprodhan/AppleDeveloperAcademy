import SwiftUI

/// The 4-digit PIN boxes used everywhere the app asks for the parent PIN. It submits on
/// the 4th digit, shakes and clears on a wrong PIN, and locks for 30 seconds after 5 wrong
/// tries so a kid can't keep guessing. Digits show as dots, never as numbers.
struct PINEntryView: View {
    /// Returns true if the PIN is right. This view handles the shaking, clearing and
    /// lockout; callers only say how to check the PIN.
    let verify: (String) -> Bool
    var onSuccess: () -> Void = {}
    /// Change this number to clear the boxes for the next step (e.g. enter → confirm).
    /// Better than `.id(...)`, which rebuilds the field and makes the keyboard jump.
    var resetKey: Int = 0
    /// Locks entry for 30 seconds after 5 wrong tries. Turned off while choosing a new PIN,
    /// where a mismatch is a typo, not someone guessing.
    var limitsAttempts: Bool = true
    /// Shown under the boxes after a wrong PIN, so it isn't only the shake that says so.
    /// Screens that explain mistakes themselves (setting or changing the PIN) pass nil.
    var wrongPINMessage: String? = "That PIN isn't right. Try again."

    @State private var digits: [String] = ["", "", "", ""]
    @State private var shakeTrigger: CGFloat = 0
    @State private var wrongAttempts = 0
    @State private var lockedUntil: Date?
    /// True right after 4 digits were checked. The hidden text field can report the same
    /// 4 digits a second time; without this, that echo was checked again against the next
    /// step (the current PIN got saved as the "new" one, or the confirm step passed by
    /// itself). Cleared as soon as the parent starts typing again.
    @State private var justSubmitted = false
    @State private var showsWrongMessage = false
    @FocusState private var isFocused: Bool

    private var isLocked: Bool { lockedUntil != nil }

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

            if let lockedUntil {
                // Counts down only during a lockout, so no timer runs the rest of the time.
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let seconds = max(0, Int(lockedUntil.timeIntervalSince(context.date).rounded(.up)))
                    Text("Too many tries. Try again in \(seconds)s.")
                        .font(.footnote)
                        .foregroundStyle(DesignSystem.Colors.dangerRed)
                }
                .transition(.opacity)
            } else if showsWrongMessage, let wrongPINMessage {
                Text(wrongPINMessage)
                    .font(.footnote.bold())
                    .foregroundStyle(DesignSystem.Colors.dangerRed)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }
        }
        .onAppear { isFocused = true }
        .task(id: lockedUntil) {
            guard let lockedUntil else { return }
            try? await Task.sleep(for: .seconds(max(0, lockedUntil.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            self.lockedUntil = nil
            isFocused = true
        }
        .onChange(of: resetKey) {
            digits = ["", "", "", ""]
            wrongAttempts = 0
            showsWrongMessage = false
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
        if justSubmitted {
            guard capped.count < 4 else { return }
            justSubmitted = false
            showsWrongMessage = false
        }
        digits = capped.map(String.init) + Array(repeating: "", count: 4 - capped.count)
        if capped.count == 4 {
            submit(capped)
        }
    }

    private func submit(_ pin: String) {
        justSubmitted = true
        if verify(pin) {
            wrongAttempts = 0
            onSuccess()
        } else {
            wrongAttempts += 1
            showsWrongMessage = true
            if let wrongPINMessage {
                UIAccessibility.post(notification: .announcement, argument: wrongPINMessage)
            }
            withAnimation(.default) { shakeTrigger += 1 }
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            digits = ["", "", "", ""]
            if limitsAttempts && wrongAttempts >= 5 {
                lockedUntil = Date().addingTimeInterval(30)
                wrongAttempts = 0
            }
        }
    }
}

/// A small "Parents only" sheet that asks for the PIN before something only a parent
/// should do, like editing the chore list.
struct ParentPINSheet: View {
    var message: String
    var onVerified: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollingScreen {
                VStack(spacing: 22) {
                    Spacer()
                    Image(systemName: "lock.fill")
                        .font(.title2)
                        .foregroundStyle(DesignSystem.Colors.onAccent)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(DesignSystem.Colors.accentYellow))
                        .accessibilityHidden(true) // decorative
                    VStack(spacing: 6) {
                        Text("Parents only")
                            .font(DesignSystem.Typography.headline(24))
                            .foregroundStyle(DesignSystem.Colors.navyText)
                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(DesignSystem.Colors.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    PINEntryView(verify: PINStore.verify, onSuccess: onVerified)
                    Spacer()
                    Spacer()
                }
                .padding(DesignSystem.Metrics.screenPadding)
            }
            .background(DesignSystem.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

/// A quick side-to-side wiggle for a wrong PIN. It's small, so unlike the confetti it
/// still plays when Reduce Motion is on.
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
