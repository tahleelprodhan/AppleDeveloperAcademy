import Foundation
import UIKit

/// Something a kid can save for (bike, phone…), listed in Resources/Goals3D/catalog.json.
/// Each item has a small 3D model (`<id>.usdz`) and a picture (`<id>.png`). To add one,
/// drop both files into Goals3D and add a line to catalog.json. No code changes needed.
struct GoalItem: Identifiable, Hashable, Decodable, Sendable {
    let id: String
    /// Short name on the picker tile ("Bike").
    let name: String
    /// Starting goal name ("New bike"); the parent can change it.
    let goalName: String
    /// Starting price in whole dollars; the parent can change it.
    let suggestedPrice: Int
    /// Who made the 3D model, and its license. Most are CC BY, so we must credit the author.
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

/// Keeps decoded thumbnails in memory so they aren't decoded again on every redraw.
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
