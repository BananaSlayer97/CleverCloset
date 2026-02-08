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
/// 将图片发送给 AI API 进行服装识别
class AIRecognitionService {
    
    static let shared = AIRecognitionService()
    
    /// AI API 配置
    private let apiURL = "https://api.openai.com/v1/chat/completions"
    private let model = "gpt-4o"
    
    private init() {}
    
    // MARK: - 图片转 Base64
    
    /// 将 NSImage 转换为 Base64 字符串
    /// - Parameter image: 要转换的图片
    /// - Returns: Base64 编码的字符串
    func imageToBase64(_ image: NSImage) -> String? {
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            return nil
        }
        return jpegData.base64EncodedString()
    }
    
    /// 从文件路径加载图片并转换为 Base64
    /// - Parameter path: 图片文件路径
    /// - Returns: Base64 编码的字符串
    func imageToBase64(from path: String) -> String? {
        let url = ImageManager.shared.imageURL(for: path)
        guard let image = NSImage(contentsOf: url) else { return nil }
        return imageToBase64(image)
    }
    
    // MARK: - AI API 调用
    
    /// 识别图片中的服装信息
    /// - Parameters:
    ///   - image: 要识别的图片
    ///   - completion: 完成回调,返回识别结果
    func recognizeClothing(image: NSImage, completion: @escaping (AIRecognitionResult?) -> Void) {
        guard let base64 = imageToBase64(image) else {
            completion(nil)
            return
        }
        
        callAIAPI(base64Image: base64, completion: completion)
    }
    
    /// 调用 AI API
    private func callAIAPI(base64Image: String, completion: @escaping (AIRecognitionResult?) -> Void) {
        // 检查 API Key
        guard let apiKey = KeychainManager.shared.openAIKey, !apiKey.isEmpty else {
            print("未配置 OpenAI API Key")
            completion(nil)
            return
        }
        
        guard let url = URL(string: apiURL) else {
            completion(nil)
            return
        }
        
        // 构建请求体
        let prompt = """
        你是服装识别 AI。请根据输入图片,输出 JSON。不要输出任何解释文字。

        JSON Schema:
        {
          "category": "",
          "subCategory": "",
          "season": [],
          "colors": [],
          "materials": [],
          "brand": null
        }
        """
        
        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": prompt
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)"
                            ]
                        ]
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
        
        // 创建请求
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = httpBody
        
        // 发送请求
        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            
            // 解析响应
            let result = self.parseResponse(data)
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }
    
    // MARK: - 响应解析
    
    /// 解析 AI API 响应
    private func parseResponse(_ data: Data) -> AIRecognitionResult? {
        // 解析 OpenAI 响应结构
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            return nil
        }
        
        // 解析内容中的 JSON
        guard let contentData = content.data(using: .utf8) else {
            return nil
        }
        
        let decoder = JSONDecoder()
        return try? decoder.decode(AIRecognitionResult.self, from: contentData)
    }
    
    // MARK: - 映射到 ClothingItem
    
    /// 将 AI 识别结果应用到 ClothingItem
    /// - Parameters:
    ///   - result: AI 识别结果
    ///   - item: 要更新的 ClothingItem
    func applyResult(_ result: AIRecognitionResult, to item: ClothingItem) {
        item.category = result.category
        item.subCategory = result.subCategory.isEmpty ? nil : result.subCategory
        item.season = result.season
        item.colors = result.colors
        item.materials = result.materials
        item.brand = result.brand
    }
}

// MARK: - 便捷扩展

extension ClothingItem {
    
    /// 使用 AI 识别图片并更新属性
    /// - Parameters:
    ///   - image: 要识别的图片
    ///   - completion: 完成回调,返回是否成功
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
