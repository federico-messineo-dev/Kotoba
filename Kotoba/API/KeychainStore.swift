import Foundation
import Security

// La chiave API vive solo nel Keychain: mai in UserDefaults, mai in chiaro nei log.
struct KeychainStore: Sendable {
    static let deepSeek = KeychainStore(
        service: "it.fredstudio.kotoba",
        account: "deepseek-api-key"
    )

    static let fish = KeychainStore(
        service: "it.fredstudio.kotoba",
        account: "fish-audio-key"
    )

    /// Ogni provider ha la sua voce: cambiare provider non cancella la chiave dell'altro.
    static func forProvider(_ provider: AIProvider) -> KeychainStore {
        KeychainStore(service: "it.fredstudio.kotoba", account: provider.keychainAccount)
    }

    let service: String
    let account: String

    var hasKey: Bool {
        (try? read())?.isEmpty == false
    }

    func read() throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw KeychainError.status(status)
        }
        guard let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        return value
    }

    func save(_ value: String) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw KeychainError.emptyValue
        }

        try delete()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(trimmed.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.status(status)
        }
    }

    func delete() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.status(status)
        }
    }
}

enum KeychainError: LocalizedError {
    case emptyValue
    case invalidData
    case status(OSStatus)

    var errorDescription: String? {
        switch self {
        case .emptyValue:
            return "La chiave non può essere vuota."
        case .invalidData:
            return "La chiave salvata non è leggibile."
        case .status(let status):
            return "Impossibile accedere al Keychain (codice \(status))."
        }
    }
}
