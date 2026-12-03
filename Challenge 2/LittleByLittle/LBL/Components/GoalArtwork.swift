import SwiftUI

/// A flat picture of a goal for small spots (the goal row, tiles, the chores banner, the
/// celebration): the parent's photo, the item's picture, or a cardboard box.
struct GoalArtwork: View {
    var item: GoalItem?
    var photo: Data?
    /// A name for `photo`, so it's decoded once instead of on every redraw.
    var photoKey: String?

    var body: some View {
        if let photo, let image = PhotoCache.image(for: photo, key: photoKey) {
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
        self.init(item: goal.item, photo: goal.item == nil ? goal.photo : nil, photoKey: goal.id.uuidString)
    }
}

/// Keeps decoded goal photos in memory so the home screen and chores banner don't
/// decode the same JPEG on every redraw. Photos without a key are decoded each time.
@MainActor
enum PhotoCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 30
        return cache
    }()

    static func image(for data: Data, key: String?) -> UIImage? {
        guard let key else { return UIImage(data: data) }
        let cacheKey = "\(key)-\(data.count)" as NSString
        if let cached = cache.object(forKey: cacheKey) { return cached }
        guard let image = UIImage(data: data) else { return nil }
        cache.setObject(image, forKey: cacheKey)
        return image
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
