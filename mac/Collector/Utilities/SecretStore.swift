import Foundation
import Security

/// Stores the sync user id and key outside UserDefaults.
protocol SecretStore {
    func string(for account: String) -> String?
    func set(_ value: String?, for account: String) throws
}

enum SecretStoreError: Error {
    case unexpectedStatus(OSStatus)
}

struct KeychainStore: SecretStore {
    var service: String = "com.rrzq.Collector.sync"

    func string(for account: String) -> String? {
        var query = base(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func set(_ value: String?, for account: String) throws {
        let query = base(account)
        SecItemDelete(query as CFDictionary)
        guard let value, !value.isEmpty else { return }
        var insert = query
        insert[kSecValueData as String] = Data(value.utf8)
        insert[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(insert as CFDictionary, nil)
        guard status == errSecSuccess else { throw SecretStoreError.unexpectedStatus(status) }
    }

    private func base(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}

/// In-memory stand-in for tests.
final class MemorySecretStore: SecretStore {
    private var values: [String: String] = [:]

    func string(for account: String) -> String? {
        values[account]
    }

    func set(_ value: String?, for account: String) throws {
        if let value, !value.isEmpty {
            values[account] = value
        } else {
            values[account] = nil
        }
    }
}
