import Foundation
import Security

protocol TokenStoring {
    func saveToken(_ token: String) throws
    func getToken() -> String?
    func clearToken()
}

enum TokenStoreError: LocalizedError {
    case unhandledStatus(OSStatus)

    var errorDescription: String? {
        switch self {
        case .unhandledStatus(let status):
            return "Keychain gagal memproses token dengan status \(status)."
        }
    }
}

final class TokenManager: TokenStoring {
    static let shared = TokenManager()

    private let service = Bundle.main.bundleIdentifier ?? "com.brewledger.BrewLedger"
    private let account = "jwt_token"

    private init() {}

    func saveToken(_ token: String) throws {
        let encodedToken = Data(token.utf8)
        let query = baseQuery
        let attributes: [String: Any] = [kSecValueData as String: encodedToken]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)

        if updateStatus == errSecItemNotFound {
            var createQuery = query
            createQuery[kSecValueData as String] = encodedToken
            createQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

            let createStatus = SecItemAdd(createQuery as CFDictionary, nil)
            guard createStatus == errSecSuccess else {
                throw TokenStoreError.unhandledStatus(createStatus)
            }
        } else if updateStatus != errSecSuccess {
            throw TokenStoreError.unhandledStatus(updateStatus)
        }
    }

    func getToken() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    func clearToken() {
        SecItemDelete(baseQuery as CFDictionary)
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
