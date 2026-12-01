import SwiftUI

/// Screen 03. Shown right after onboarding, and again as "home" any time there is no
/// goal yet. Once a goal exists, RootView shows the Goals carousel instead.
struct WelcomeView: View {
    let parent: ParentAccount

    @State private var showingCreateGoal = false
    @State private var showingSettings = false
    @State private var showingHistory = false

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button { showingSettings = true } label: {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.title2)
                        .foregroundStyle(DesignSystem.Colors.primaryBlue)
                }
                .frame(minWidth: DesignSystem.Metrics.minTapTarget, minHeight: DesignSystem.Metrics.minTapTarget)
                .accessibilityLabel("Account settings")
            }

            Spacer()

            Text("Welcome!")
                .font(DesignSystem.Typography.headline(36))
                .foregroundStyle(DesignSystem.Colors.navyText)

            Button { showingCreateGoal = true } label: {
                VStack(spacing: 16) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(DesignSystem.Colors.accentYellow)
                    Text("Tap to begin")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(DesignSystem.Colors.primaryBlue)
                .clipShape(RoundedRectangle(cornerRadius: 28))
            }
            .accessibilityLabel("Tap to begin, create your first goal")

            Text("Your goal image will appear here\nafter you create a goal")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Spacer()

            Button("View history") { showingHistory = true }
                .font(.subheadline.bold())
                .foregroundStyle(DesignSystem.Colors.primaryBlue)
                .frame(minHeight: DesignSystem.Metrics.minTapTarget)
        }
        .padding(DesignSystem.Metrics.screenPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DesignSystem.Colors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showingCreateGoal) {
            NavigationStack { SelectChoresView(onFinished: { showingCreateGoal = false }) }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack { AccountSettingsView(parent: parent) }
        }
        .sheet(isPresented: $showingHistory) {
            NavigationStack { HistoryView() }
        }
    }
}

#Preview {
    NavigationStack {
        WelcomeView(parent: ParentAccount(name: "Jordan Parker", email: "jordan@example.com"))
    }
    .modelContainer(SampleData.container)
}
