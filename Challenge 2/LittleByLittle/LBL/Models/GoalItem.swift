import Foundation
import UIKit

/// One thing a kid can save for (bike, game console…), read from
/// Resources/Goals3D/catalog.json. Each item ships a small USDZ model, shown live in 3D,
/// and a PNG thumbnail for pickers and lists. To add an item, drop `<id>.usdz` and
/// `<id>.png` into Goals3D and add a line to catalog.json — no code changes needed.
struct GoalItem: Identifiable, Hashable, Decodable, Sendable {
    let id: String
    /// Short label for the picker tile ("Bike").
    let name: String
    /// What the goal is called once chosen ("New bike"); the parent can edit it.
    let goalName: String
    /// Starting price in whole dollars; the parent can edit it.
    let suggestedPrice: Int
    /// Attribution for the 3D model (most are CC BY, which requires crediting the author).
    let author: String?
    let license: String?
    let source: String?

    var modelURL: URL? { Bundle.main.url(forResource: id, withExtension: "usdz", subdirectory: "Goals3D") }
    var thumbnailURL: URL? { Bundle.main.url(forResource: id, withExtension: "png", subdirectory: "Goals3D") }

    static let catalog: [GoalItem] = {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json", subdirectory: "Goals3D"),
              let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([GoalItem].self, from: data) else { return [] }
        return items
    }()

    static func item(withID id: String?) -> GoalItem? {
        guard let id else { return nil }
        return catalog.first { $0.id == id }
    }
}

/// Thumbnails are tiny, but decoding a PNG on every SwiftUI redraw still adds up.
@MainActor
enum ThumbnailCache {
    private static var images: [String: UIImage] = [:]

    static func image(for item: GoalItem) -> UIImage? {
        if let cached = images[item.id] { return cached }
        guard let url = item.thumbnailURL, let image = UIImage(contentsOfFile: url.path) else { return nil }
        images[item.id] = image
        return image
    }
}

extension Goal {
    /// The catalog item this goal was made from, or nil for a "Something else" goal.
    var item: GoalItem? { GoalItem.item(withID: itemID) }
}
