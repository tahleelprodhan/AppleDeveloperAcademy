import SwiftUI

/// Coordinates the two first-launch screens: Account, then Set PIN. Screen 03 (Welcome)
/// isn't part of this flow — RootView shows it on its own once onboarding is done, since
/// it's also what reappears later as "home" until the first goal is created.
struct OnboardingFlow: View {
    var onComplete: () -> Void

    private enum Step: Hashable { case setPIN }

    @State private var path: [Step] = []

    var body: some View {
        NavigationStack(path: $path) {
            AccountSetupView(onNext: { path.append(.setPIN) })
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .setPIN:
                        SetPINView(onComplete: onComplete)
                    }
                }
        }
    }
}
