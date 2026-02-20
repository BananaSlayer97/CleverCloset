//
//  AIProvider.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation

/// AI 提供商枚举
enum AIProvider: String, CaseIterable, Identifiable, Codable {
    case openAI = "openai"
    case gemini = "gemini"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .openAI: return "OpenAI"
        case .gemini: return "Google Gemini"
        }
    }
    
    /// 可用的模型列表
    var availableModels: [String] {
        switch self {
        case .openAI:
            return ["gpt-4o", "gpt-4o-mini", "gpt-4-turbo", "gpt-4"]
        case .gemini:
            return ["gemini-2.0-flash", "gemini-2.0-flash-lite", "gemini-2.5-flash", "gemini-3.0-flash", "gemini-1.5-flash", "gemini-1.5-pro"]
        }
    }
    
    /// 默认模型
    var defaultModel: String {
        switch self {
        case .openAI: return "gpt-4o"
        case .gemini: return "gemini-2.0-flash"
        }
    }
    
    var description: String {
        switch self {
        case .openAI: return "GPT-4o Vision"
        case .gemini: return "Gemini 2.0 Flash"
        }
    }
    
    var icon: String {
        switch self {
        case .openAI: return "brain.head.profile"
        case .gemini: return "sparkles"
        }
    }
    
    var apiURLHint: String {
        switch self {
        case .openAI: return "https://api.openai.com"
        case .gemini: return "https://generativelanguage.googleapis.com"
        }
    }
    
    var helpURL: URL? {
        switch self {
        case .openAI: return URL(string: "https://platform.openai.com/api-keys")
        case .gemini: return URL(string: "https://aistudio.google.com/app/apikey")
        }
    }
}

/// AI 提供商配置
struct AIProviderConfig: Codable {
    var provider: AIProvider
    var apiKey: String
    var apiURL: String?
    var model: String?
    
    var effectiveAPIURL: String {
        if let url = apiURL, !url.isEmpty {
            return url
        }
        switch provider {
        case .openAI:
            return "https://api.openai.com/v1/chat/completions"
        case .gemini:
            return "https://generativelanguage.googleapis.com/v1beta/models"
        }
    }
    
    var effectiveModel: String {
        if let model = model, !model.isEmpty {
            return model
        }
        return provider.defaultModel
    }
}

/// AI 配置管理器
class AIConfigManager {
    static let shared = AIConfigManager()
    
    private let defaults = UserDefaults.standard
    private let providerKey = "com.clevercloset.ai.provider"
    private let configsKey = "com.clevercloset.ai.configs"
    private let recognitionModeKey = "com.clevercloset.ai.defaultMode"
    
    enum RecognitionMode: String, Codable {
        case ai, local
    }
    
    private init() {}
    
    // MARK: - 当前提供商
    
    var currentProvider: AIProvider {
        get {
            guard let raw = defaults.string(forKey: providerKey),
                  let provider = AIProvider(rawValue: raw) else {
                return .openAI
            }
            return provider
        }
        set {
            defaults.set(newValue.rawValue, forKey: providerKey)
        }
    }
    
    // MARK: - 获取配置
    
    func getConfig(for provider: AIProvider) -> AIProviderConfig {
        let apiKey = getAPIKey(for: provider)
        let apiURL = getAPIURL(for: provider)
        let model = getModel(for: provider)
        
        return AIProviderConfig(
            provider: provider,
            apiKey: apiKey,
            apiURL: apiURL,
            model: model
        )
    }
    
    var currentConfig: AIProviderConfig {
        getConfig(for: currentProvider)
    }
    
    // MARK: - API Key 管理
    
    private func keychainKey(for provider: AIProvider) -> String {
        "com.clevercloset.ai.\(provider.rawValue).apikey"
    }
    
    func getAPIKey(for provider: AIProvider) -> String {
        (try? KeychainManager.shared.get(key: keychainKey(for: provider))) ?? ""
    }
    
    func setAPIKey(_ key: String, for provider: AIProvider) {
        if key.isEmpty {
            try? KeychainManager.shared.delete(key: keychainKey(for: provider))
        } else {
            try? KeychainManager.shared.save(key: keychainKey(for: provider), value: key)
        }
    }
    
    // MARK: - API URL 管理
    
    private func apiURLKey(for provider: AIProvider) -> String {
        "com.clevercloset.ai.\(provider.rawValue).apiurl"
    }
    
    func getAPIURL(for provider: AIProvider) -> String? {
        defaults.string(forKey: apiURLKey(for: provider))
    }
    
    func setAPIURL(_ url: String?, for provider: AIProvider) {
        if let url = url, !url.isEmpty {
            defaults.set(url, forKey: apiURLKey(for: provider))
        } else {
            defaults.removeObject(forKey: apiURLKey(for: provider))
        }
    }
    
    // MARK: - Model 管理
    
    private func modelKey(for provider: AIProvider) -> String {
        "com.clevercloset.ai.\(provider.rawValue).model"
    }
    
    func getModel(for provider: AIProvider) -> String? {
        defaults.string(forKey: modelKey(for: provider))
    }
    
    func setModel(_ model: String?, for provider: AIProvider) {
        if let model = model, !model.isEmpty {
            defaults.set(model, forKey: modelKey(for: provider))
        } else {
            defaults.removeObject(forKey: modelKey(for: provider))
        }
    }
    
    // MARK: - 检查配置
    
    func isConfigured(for provider: AIProvider) -> Bool {
        !getAPIKey(for: provider).isEmpty
    }
    
    var isCurrentProviderConfigured: Bool {
        isConfigured(for: currentProvider)
    }
    
    // MARK: - 模式管理
    
    var defaultRecognitionMode: RecognitionMode {
        get {
            guard let raw = defaults.string(forKey: recognitionModeKey),
                  let mode = RecognitionMode(rawValue: raw) else {
                return .local // 默认使用本地模式以获得更快的体验
            }
            return mode
        }
        set {
            defaults.set(newValue.rawValue, forKey: recognitionModeKey)
        }
    }
}
