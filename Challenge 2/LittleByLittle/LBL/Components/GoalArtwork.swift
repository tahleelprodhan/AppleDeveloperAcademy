import SwiftUI

/// A flat picture of a goal for small places (chips, tiles, the chores header, the
/// celebration): the parent's own photo, the catalog thumbnail, or a cardboard box.
struct GoalArtwork: View {
    var item: GoalItem?
    var photo: Data?

    var body: some View {
        if let photo, let image = UIImage(data: photo) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else if let item, let image = ThumbnailCache.image(for: item) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "shippingbox.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(DesignSystem.Colors.cardboard)
                .padding(8)
        }
    }
}

extension GoalArtwork {
    init(goal: Goal) {
        self.init(item: goal.item, photo: goal.item == nil ? goal.photo : nil)
    }
}

/// Shrinks a tile slightly while it's pressed, so taps feel physical.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
