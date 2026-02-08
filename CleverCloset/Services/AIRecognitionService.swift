//
//  AIRecognitionService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import AppKit

/// AI 识别结果
struct AIRecognitionResult: Codable {
    let category: String
    let subCategory: String
    let season: [String]
    let colors: [String]
    let materials: [String]
    let brand: String?
}

/// AI 识别服务
/// 支持多个 AI 提供商
class AIRecognitionService {
    
    static let shared = AIRecognitionService()
    
    private init() {}
    
    // MARK: - 图片转 Base64
    
    func imageToBase64(_ image: NSImage) -> String? {
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            return nil
        }
        return jpegData.base64EncodedString()
    }
    
    func imageToBase64(from path: String) -> String? {
        let url = ImageManager.shared.imageURL(for: path)
        guard let image = NSImage(contentsOf: url) else { return nil }
        return imageToBase64(image)
    }
    
    // MARK: - 识别入口
    
    func recognizeClothing(image: NSImage, completion: @escaping (AIRecognitionResult?) -> Void) {
        guard let base64 = imageToBase64(image) else {
            completion(nil)
            return
        }
        
        let config = AIConfigManager.shared.currentConfig
        
        guard !config.apiKey.isEmpty else {
            print("未配置 \(config.provider.displayName) API Key")
            completion(nil)
            return
        }
        
        switch config.provider {
        case .openAI:
            callOpenAI(base64Image: base64, config: config, completion: completion)
        case .gemini:
            callGemini(base64Image: base64, config: config, completion: completion)
        }
    }
    
    // MARK: - OpenAI API
    
    private func callOpenAI(base64Image: String, config: AIProviderConfig, completion: @escaping (AIRecognitionResult?) -> Void) {
        guard let url = URL(string: config.effectiveAPIURL) else {
            print("❌ [AI] 无效的 API URL: \(config.effectiveAPIURL)")
            completion(nil)
            return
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
            completion(nil)
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = httpBody
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("❌ [AI] 网络错误: \(error.localizedDescription)")
                DispatchQueue.main.async { completion(nil) }
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 [AI] HTTP 状态码: \(httpResponse.statusCode)")
            }
            
            guard let data = data else {
                print("❌ [AI] 无响应数据")
                DispatchQueue.main.async { completion(nil) }
                return
            }
            
            // 打印原始响应用于调试
            if let responseString = String(data: data, encoding: .utf8) {
                print("📥 [AI] 响应: \(responseString.prefix(500))...")
            }
            
            let result = self.parseOpenAIResponse(data)
            if result == nil {
                print("❌ [AI] 解析响应失败")
            } else {
                print("✅ [AI] 识别成功")
            }
            DispatchQueue.main.async { completion(result) }
        }.resume()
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
    
    private func callGemini(base64Image: String, config: AIProviderConfig, completion: @escaping (AIRecognitionResult?) -> Void) {
        let model = config.effectiveModel
        let urlString = "\(config.effectiveAPIURL)/\(model):generateContent?key=\(config.apiKey)"
        
        guard let url = URL(string: urlString) else {
            print("❌ [Gemini] 无效的 API URL")
            completion(nil)
            return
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
            completion(nil)
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = httpBody
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("❌ [Gemini] 网络错误: \(error.localizedDescription)")
                DispatchQueue.main.async { completion(nil) }
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 [Gemini] HTTP 状态码: \(httpResponse.statusCode)")
            }
            
            guard let data = data else {
                print("❌ [Gemini] 无响应数据")
                DispatchQueue.main.async { completion(nil) }
                return
            }
            
            // 打印原始响应用于调试
            if let responseString = String(data: data, encoding: .utf8) {
                print("📥 [Gemini] 响应: \(responseString.prefix(500))...")
            }
            
            let result = self.parseGeminiResponse(data)
            if result == nil {
                print("❌ [Gemini] 解析响应失败")
            } else {
                print("✅ [Gemini] 识别成功")
            }
            DispatchQueue.main.async { completion(result) }
        }.resume()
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
        let validColors = result.colors.compactMap { ClothingColor.from(identifier: $0.lowercased())?.identifier }
        
        // 校验材质 (匹配中文 rawValue)
        let validMaterials = result.materials.filter { mat in
            ClothingMaterial.allCases.contains { $0.rawValue == mat }
        }
        
        return AIRecognitionResult(
            category: validCategory,
            subCategory: result.subCategory,
            season: finalSeasons,
            colors: validColors.isEmpty ? result.colors : validColors,
            materials: validMaterials.isEmpty ? result.materials : validMaterials,
            brand: result.brand
        )
    }
    
    // MARK: - 提示词
    
    private var recognitionPrompt: String {
        """
        你是服装识别 AI。请分析图片中的衣物，直接输出纯 JSON 格式的结果。不要输出解释文字或其他内容。

        JSON 字段定义与取值要求：
        1. "category": 必须是以下五个英文词之一：
           - "top" (上衣)
           - "bottom" (裤子)
           - "outer" (外套/大衣)
           - "shoes" (鞋子)
           - "accessory" (配饰/包袋/围巾)

        2. "subCategory": 具体类别名称（中文），如“连帽卫衣”、“直筒牛仔裤”、“切尔西靴”。

        3. "season": 适用季节，必须是以下单词的数组：
           - ["spring", "summer", "autumn", "winter"]

        4. "colors": 衣物主颜色，必须使用以下预定义英文标识符的数组：
           - white, black, gray, red, blue, green, yellow, brown, pink, purple, orange, navy, beige

        5. "materials": 材质（中文列表），如 ["棉", "羊毛", "牛仔布", "尼龙"]。

        6. "brand": 品牌名称 (中文或英文)，若识别不出则返回 null。

        输出示例：
        {
          "category": "outer",
          "subCategory": "大衣",
          "season": ["autumn", "winter"],
          "colors": ["navy"],
          "materials": ["羊毛", "混纺"],
          "brand": "Uniqlo"
        }
        """
    }
    
    // MARK: - 应用结果
    
    func applyResult(_ result: AIRecognitionResult, to item: ClothingItem) {
        item.category = result.category
        item.subCategory = result.subCategory.isEmpty ? nil : result.subCategory
        item.season = result.season
        item.colors = result.colors
        item.materials = result.materials
        item.brand = result.brand
    }
}

// MARK: - ClothingItem 扩展

extension ClothingItem {
    func recognizeWithAI(image: NSImage, completion: @escaping (Bool) -> Void) {
        AIRecognitionService.shared.recognizeClothing(image: image) { result in
            guard let result = result else {
                completion(false)
                return
            }
            AIRecognitionService.shared.applyResult(result, to: self)
            completion(true)
        }
    }
}
