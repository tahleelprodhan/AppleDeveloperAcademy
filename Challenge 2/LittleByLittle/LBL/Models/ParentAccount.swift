import Foundation
import SwiftData

/// The one and only account in the app. There are no child accounts or profiles —
/// kids use the app without ever being identified, per the privacy requirements.
/// The PIN is intentionally NOT stored here: it lives only in the Keychain, see PINStore.
@Model
final class ParentAccount {
    var name: String
    var email: String

    // externalStorage keeps large blobs out of the main database file.
    @Attribute(.externalStorage) var photo: Data?

    init(name: String, email: String, photo: Data? = nil) {
        self.name = name
        self.email = email
        self.photo = photo
    }
}
