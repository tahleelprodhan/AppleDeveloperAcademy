import SwiftUI

/// The dark pill message ("Photo uploaded", "Chore sent back") that appears over the
/// screen. It stays 4 seconds (10 with VoiceOver on), VoiceOver reads it out, and tapping
/// it closes it sooner.
struct ToastModifier: ViewModifier {
    @Binding var isPresented: Bool
    let message: String

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if isPresented {
                Text(message)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.85))
                    .clipShape(Capsule())
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onTapGesture { withAnimation { isPresented = false } }
                    .accessibilityAddTraits(.isStaticText)
                    .task {
                        UIAccessibility.post(notification: .announcement, argument: message)
                        let seconds = UIAccessibility.isVoiceOverRunning ? 10.0 : 4.0
                        try? await Task.sleep(for: .seconds(seconds))
                        guard !Task.isCancelled else { return }
                        withAnimation { isPresented = false }
                    }
            }
        }
        .animation(.default, value: isPresented)
    }
}

extension View {
    func toast(isPresented: Binding<Bool>, message: String) -> some View {
        modifier(ToastModifier(isPresented: isPresented, message: message))
    }
}
