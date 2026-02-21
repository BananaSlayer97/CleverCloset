//
//  AIRecognitionService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// AI 识别结果
struct AIRecognitionResult: Codable {
    let category: String
    let subCategory: String
    let season: [String]
    var colors: [String]?
    let materials: [String]?
    let brand: String?
    
    // Enriched fields
    let style: String?
    let fit: String?
    let occasion: [String]?
    let pattern: String?
    let description: String?
    let cutoutImageBase64: String? // Optional: for AI-generated cutout
}

/// AI 识别服务
/// 支持多个 AI 提供商
@MainActor
class AIRecognitionService {
    
    static let shared = AIRecognitionService()
    
    private init() {}
    
    // MARK: - 图片转 Base64
    
    func imageToBase64(_ image: PlatformImage) -> String? {
        #if os(macOS)
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            return nil
        }
        return jpegData.base64EncodedString()
        #else
        guard let jpegData = image.jpegData(compressionQuality: 0.8) else {
            return nil
        }
        return jpegData.base64EncodedString()
        #endif
    }
    
    func imageToBase64(from path: String) -> String? {
        let url = ImageManager.shared.imageURL(for: path)
        #if os(macOS)
        guard let image = NSImage(contentsOf: url) else { return nil }
        #else
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        #endif
        return imageToBase64(image)
    }
    
    // MARK: - 识别入口
    
    func recognizeClothing(image: PlatformImage) async -> AIRecognitionResult? {
        guard let base64 = imageToBase64(image) else {
            return nil
        }
        
        let config = AIConfigManager.shared.currentConfig
        
        guard !config.apiKey.isEmpty else {
            print("未配置 \(config.provider.displayName) API Key")
            return nil
        }
        
        switch config.provider {
        case .openAI:
            return await callOpenAI(base64Image: base64, config: config)
        case .gemini:
            return await callGemini(base64Image: base64, config: config)
        }
    }
    
    // MARK: - OpenAI API
    
    private func callOpenAI(base64Image: String, config: AIProviderConfig) async -> AIRecognitionResult? {
        guard let url = URL(string: config.effectiveAPIURL) else {
            print("❌ [AI] 无效的 API URL: \(config.effectiveAPIURL)")
            return nil
        }
        
        print("🔄 [AI] 开始调用 \(config.provider.displayName)")
        print("📍 [AI] API URL: \(config.effectiveAPIURL)")
        print("🤖 [AI] 模型: \(config.effectiveModel)")
        
        let prompt = recognitionPrompt
        
        let requestBody: [String: Any] = [
            "model": config.effectiveModel,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": prompt],
                        ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64Image)"]]
                    ]
                ]
            ],
            "max_tokens": 500,
            "response_format": ["type": "json_object"]
        ]
        
        guard let httpBody = try? JSONSerialization.data(withJSONObject: requestBody) else {
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = httpBody
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 [AI] HTTP 状态码: \(httpResponse.statusCode)")
            }
            
            // 打印原始响应用于调试
            if let responseString = String(data: data, encoding: .utf8) {
                print("📥 [AI] 响应: \(responseString.prefix(500))...")
            }
            
            let result = parseOpenAIResponse(data)
            if result == nil {
                print("❌ [AI] 解析响应失败")
            } else {
                print("✅ [AI] 识别成功")
            }
            return result
        } catch {
            print("❌ [AI] 网络错误: \(error.localizedDescription)")
            return nil
        }
    }
    
    private func parseOpenAIResponse(_ data: Data) -> AIRecognitionResult? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            return nil
        }
        
        return self.cleanAndDecodeJSON(content)
    }
    
    // MARK: - Gemini API
    
    private func callGemini(base64Image: String, config: AIProviderConfig) async -> AIRecognitionResult? {
        let model = config.effectiveModel
        let urlString = "\(config.effectiveAPIURL)/\(model):generateContent"
        
        guard let url = URL(string: urlString) else {
            print("❌ [Gemini] 无效的 API URL")
            return nil
        }
        
        print("🔄 [Gemini] 开始调用")
        print("📍 [Gemini] API URL: \(config.effectiveAPIURL)")
        print("🤖 [Gemini] 模型: \(model)")
        
        let prompt = recognitionPrompt
        
        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        [
                            "inline_data": [
                                "mime_type": "image/jpeg",
                                "data": base64Image
                            ]
                        ]
                    ]
                ]
            ],
            "generationConfig": [
                "responseMimeType": "application/json"
            ]
        ]
        
        guard let httpBody = try? JSONSerialization.data(withJSONObject: requestBody) else {
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = httpBody
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 [Gemini] HTTP 状态码: \(httpResponse.statusCode)")
            }
            
            // 打印原始响应用于调试
            if let responseString = String(data: data, encoding: .utf8) {
                print("📥 [Gemini] 响应: \(responseString.prefix(500))...")
            }
            
            let result = parseGeminiResponse(data)
            if result == nil {
                print("❌ [Gemini] 解析响应失败")
            } else {
                print("✅ [Gemini] 识别成功")
            }
            return result
        } catch {
            print("❌ [Gemini] 网络错误: \(error.localizedDescription)")
            return nil
        }
    }
    
    private func parseGeminiResponse(_ data: Data) -> AIRecognitionResult? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let firstPart = parts.first,
              let text = firstPart["text"] as? String else {
            return nil
        }
        
        return self.cleanAndDecodeJSON(text)
    }
    
    /// 清理并解码 JSON 字符串 (处理常见 AI 返回格式问题)
    private func cleanAndDecodeJSON(_ text: String) -> AIRecognitionResult? {
        var cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 移除 Markdown 代码块包裹
        if cleanText.hasPrefix("```") {
            let lines = cleanText.components(separatedBy: .newlines)
            if lines.count >= 2 {
                cleanText = lines.dropFirst().dropLast().joined(separator: "\n")
            }
        }
        
        guard let data = cleanText.data(using: .utf8) else { return nil }
        
        do {
            let result = try JSONDecoder().decode(AIRecognitionResult.self, from: data)
            return validateResult(result)
        } catch {
            #if DEBUG
            print("❌ [AI] JSON 解码失败: \(error)")
            #endif
            return nil
        }
    }
    
    /// 校验识别结果，确保属于预定义标识符
    private func validateResult(_ result: AIRecognitionResult) -> AIRecognitionResult {
        // 校验 Category
        let validCategory = ClothingCategory.from(identifier: result.category.lowercased())?.identifier ?? "top"
        
        // 校验 Seasons
        let validSeasons = result.season.compactMap { Season.from(identifier: $0.lowercased())?.identifier }
        let finalSeasons = validSeasons.isEmpty ? ["spring", "summer", "autumn", "winter"] : validSeasons
        
        // 校验颜色 (将非法颜色剔除或保留)
        let validColors = (result.colors ?? []).compactMap { ClothingColor.from(identifier: $0.lowercased())?.identifier }
        
        // 校验材质 (匹配中文 rawValue)
        let validMaterials = (result.materials ?? []).filter { mat in
            ClothingMaterial.allCases.contains { $0.rawValue == mat }
        }
        
        return AIRecognitionResult(
            category: validCategory,
            subCategory: result.subCategory,
            season: finalSeasons,
            colors: validColors.isEmpty ? result.colors : validColors,
            materials: validMaterials.isEmpty ? result.materials : validMaterials,
            brand: result.brand,
            style: result.style,
            fit: result.fit,
            occasion: result.occasion,
            pattern: result.pattern,
            description: result.description,
            cutoutImageBase64: result.cutoutImageBase64
        )
    }
    
    // MARK: - 提示词
    
    private var recognitionPrompt: String {
        """
        You are a clothing recognition AI. Analyze the image and output the results in PURE JSON format. Do not include any explanation or other text.

        JSON Field Definitions and Requirements:
        1. "category": Must be one of the following identifiers:
           - "top", "bottom", "dress", "outer", "shoes", "accessory"

        2. "subCategory": A specific subcategory identifier. Must be one from this list:
           - tShirt, shirt, sweater, hoodie, vest, tank, jeans, trousers, shorts, slacks, leggings, dress, skirt, pleatedSkirt, aLineSkirt, jacket, coat, downJacket, trenchCoat, sneakers, boots, sandals, heels, loafers

        3. "season": Applicable seasons, array of identifiers:
           - ["spring", "summer", "autumn", "winter"]

        4. "colors": Primary colors, array of identifiers:
           - white, black, gray, red, blue, green, yellow, brown, pink, purple, orange, navy, beige

        5. "materials": Material identifiers, array:
           - cotton, polyester, wool, silk, linen, denim, leather, nylon, cashmere, blend

        6. "brand": Brand name (string), or null.

        7. "style": Style category (e.g., "minimalist", "professional", "casual", "sporty", "elegant").

        8. "fit": Fit description (e.g., "slim", "oversized", "regular").

        9. "occasion": Typical occasions, array (e.g., ["work", "party", "home", "sports"]).

        10. "pattern": Pattern description (e.g., "solid", "striped", "checkered", "floral").

        11. "description": A concise professional description of the clothing item.

        12. "cutoutImageBase64": If you have background removal capabilities (like Gemini 2.0 Flash Multimedia Output), provide the cutout image as a base64 string. Otherwise, return null.

        Output Example:
        {
          "category": "outer",
          "subCategory": "coat",
          "season": ["autumn", "winter"],
          "colors": ["navy"],
          "materials": ["wool", "blend"],
          "brand": "Uniqlo",
          "style": "professional",
          "fit": "regular",
          "occasion": ["work", "commute"],
          "pattern": "solid",
          "description": "A classic navy wool blend overcoat with a clean silhouette.",
          "cutoutImageBase64": null
        }
        """
    }
    
    // MARK: - 应用结果
    
    func applyResult(_ result: AIRecognitionResult, to item: ClothingItem) {
        item.category = result.category
        item.subCategory = result.subCategory.isEmpty ? nil : result.subCategory
        item.season = result.season
        item.colors = result.colors ?? []
        item.materials = result.materials ?? []
        item.brand = result.brand
        
        // Enriched metadata
        item.style = result.style
        item.fit = result.fit
        item.occasion = result.occasion ?? []
        item.pattern = result.pattern
        item.aiDescription = result.description
        
        // Handle AI-generated cutout
        if let base64 = result.cutoutImageBase64, let data = Data(base64Encoded: base64) {
            #if os(macOS)
            let image = NSImage(data: data)
            #else
            let image = UIImage(data: data)
            #endif
            
            if let img = image, let path = ImageManager.shared.saveImage(img) {
                item.cutoutImagePath = path
                // Optional: set as primary image? For now, we keep original but store cutout
                // item.imagePath = path 
            }
        }
    }
}

// MARK: - ClothingItem 扩展

extension ClothingItem {
    @MainActor
    func recognizeWithAI(image: PlatformImage) async -> Bool {
        guard let result = await AIRecognitionService.shared.recognizeClothing(image: image) else {
            return false
        }
        AIRecognitionService.shared.applyResult(result, to: self)
        return true
    }
}
