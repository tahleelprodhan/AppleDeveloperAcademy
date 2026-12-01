import SwiftUI

/// Screen 11: a last check before uploading the photo for parent review.
struct PhotoReviewView: View {
    let chore: Chore
    let image: UIImage
    var onUpload: () -> Void
    var onRetake: () -> Void

    var body: some View {
        ZStack {
            DesignSystem.Colors.cameraBackground.ignoresSafeArea()

            VStack(spacing: 24) {
                Text("Does this show the finished chore?")
                    .font(DesignSystem.Typography.headline(22))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 40)

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Metrics.cornerRadius))
                    .overlay(alignment: .bottomLeading) {
                        Text("\(chore.title) \(CurrencyFormatter.string(from: chore.value))")
                            .font(.caption.bold())
                            .foregroundStyle(DesignSystem.Colors.navyText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(DesignSystem.Colors.accentYellow)
                            .clipShape(Capsule())
                            .padding(12)
                    }

                Spacer()

                PrimaryButton(title: "Upload", action: onUpload)
                Button("Retake", action: onRetake)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(minHeight: DesignSystem.Metrics.minTapTarget)
            }
            .padding(DesignSystem.Metrics.screenPadding)
        }
    }
}

#Preview {
    PhotoReviewView(
        chore: SampleData.populate(SampleData.container.mainContext).chores[0],
        image: UIImage(systemName: "photo") ?? UIImage(),
        onUpload: {},
        onRetake: {}
    )
}
