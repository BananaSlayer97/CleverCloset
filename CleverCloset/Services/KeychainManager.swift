//
//  KeychainManager.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import Security

/// Keychain 管理器 - 安全存储 API Keys
class KeychainManager {
    static let shared = KeychainManager()
    
    private init() {}
    
    enum KeychainError: Error {
        case duplicateItem
        case itemNotFound
        case invalidData
        case unexpectedStatus(OSStatus)
    }
    
    // MARK: - 保存
    
    func save(key: String, value: String) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        // 先删除已存在的
        SecItemDelete(query as CFDictionary)
        
        let status = SecItemAdd(query as CFDictionary, nil)
        
        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
    }
    
    // MARK: - 读取
    
    func get(key: String) throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess else {
            throw KeychainError.itemNotFound
        }
        
        guard let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        
        return value
    }
    
    // MARK: - 删除
    
    func delete(key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }
    
    // MARK: - 检查是否存在
    
    func exists(key: String) -> Bool {
        do {
            _ = try get(key: key)
            return true
        } catch {
            return false
        }
    }
}

// MARK: - API Keys

extension KeychainManager {
    private enum APIKey {
        static let openWeatherMap = "com.clevercloset.api.openweathermap"
        static let openAI = "com.clevercloset.api.openai"
    }
    
    // OpenWeatherMap
    var weatherAPIKey: String? {
        get { try? get(key: APIKey.openWeatherMap) }
        set {
            if let value = newValue {
                try? save(key: APIKey.openWeatherMap, value: value)
            } else {
                try? delete(key: APIKey.openWeatherMap)
            }
        }
    }
    
    // OpenAI
    var openAIKey: String? {
        get { try? get(key: APIKey.openAI) }
        set {
            if let value = newValue {
                try? save(key: APIKey.openAI, value: value)
            } else {
                try? delete(key: APIKey.openAI)
            }
        }
    }
}
