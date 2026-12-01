import Foundation
import CryptoKit
import Security

enum PINStoreError: Error {
    case keychainWrite(OSStatus)
}

/// Stores the parent's 4-digit PIN as a salted SHA-256 hash in the Keychain.
/// The raw PIN is never written to SwiftData, UserDefaults, or logged anywhere —
/// that's a hard privacy requirement, not just good practice, since a parent's PIN
/// is the only thing standing between a child and approving their own chores.
enum PINStore {
    private static let service = "com.lbl.app.LBL.parentPIN"
    private static let hashAccount = "pinHash"
    private static let saltAccount = "pinSalt"

    static var isSet: Bool {
        (try? read(account: hashAccount)) != nil
    }

    static func set(_ pin: String) throws {
        let salt = randomSalt()
        let hash = hash(pin: pin, salt: salt)
        try write(hash, account: hashAccount)
        try write(salt, account: saltAccount)
    }

    static func verify(_ pin: String) -> Bool {
        guard let salt = try? read(account: saltAccount),
              let storedHash = try? read(account: hashAccount) else { return false }
        return hash(pin: pin, salt: salt) == storedHash
    }

    static func deleteAll() {
        delete(account: hashAccount)
        delete(account: saltAccount)
    }

    /// Exposed (rather than private) so PINHashingTests can check the hash is salted,
    /// deterministic for a given salt, and different for different PINs.
    static func hash(pin: String, salt: Data) -> Data {
        var data = salt
        data.append(Data(pin.utf8))
        return Data(SHA256.hash(data: data))
    }

    private static func randomSalt(length: Int = 16) -> Data {
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, length, &bytes)
        return Data(bytes)
    }

    private static func write(_ data: Data, account: String) throws {
        delete(account: account) // keep set() idempotent — no duplicate-item errors on PIN change
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw PINStoreError.keychainWrite(status) }
    }

    private static func read(account: String) throws -> Data {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            throw PINStoreError.keychainWrite(status)
        }
        return data
    }

    private static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
