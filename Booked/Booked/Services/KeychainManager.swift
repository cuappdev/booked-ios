//
//  KeychainManager.swift
//  Booked
//
//  Thin wrapper over the Keychain for storing session tokens, following Uplift's pattern.
//

import Foundation
import OSLog
import Security

final class KeychainManager {

    static let shared = KeychainManager()

    private init() { }

    func save(_ value: String, forKey key: String) {
        guard let data = value.data(using: .utf8) else { return }

        let query = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key
        ] as CFDictionary
        SecItemDelete(query)

        let addQuery = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlock,
            kSecValueData: data
        ] as CFDictionary
        let status = SecItemAdd(addQuery, nil)

        if status != errSecSuccess {
            Logger.services.error("Keychain save failed for \(key): \(status)")
        }
    }

    func get(forKey key: String) -> String? {
        let query = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ] as CFDictionary

        var result: AnyObject?
        let status = SecItemCopyMatching(query, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }

    func delete(forKey key: String) {
        let query = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key
        ] as CFDictionary
        let status = SecItemDelete(query)

        if status != errSecSuccess, status != errSecItemNotFound {
            Logger.services.error("Keychain delete failed for \(key): \(status)")
        }
    }
}
