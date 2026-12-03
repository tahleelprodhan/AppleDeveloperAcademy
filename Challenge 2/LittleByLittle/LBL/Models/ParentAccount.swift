import Foundation
import SwiftData

/// The parent's account, the only account in the app. Kids never get a profile, so
/// they're never identified. The PIN isn't stored here; it lives in the Keychain
/// (see PINStore).
@Model
final class ParentAccount {
    var name: String
    var email: String

    // Kept outside the main database file, since photos are big.
    @Attribute(.externalStorage) var photo: Data?

    init(name: String, email: String, photo: Data? = nil) {
        self.name = name
        self.email = email
        self.photo = photo
    }
}
