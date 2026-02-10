//
//  LocalVisionService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import Vision
import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// 本地 Vision 识别结果
struct LocalVisionResult {
    let category: String
    let subCategory: String
    let colors: [String]
}

@MainActor
class LocalVisionService {
    static let shared = LocalVisionService()
    
    private init() {}
    
    /// 识别入口
    func recognize(image: PlatformImage) async -> LocalVisionResult? {
        #if os(macOS)
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        #else
        guard let cgImage = image.cgImage else { return nil }
        #endif
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            // 1. 类别识别
            let classifyRequest = VNClassifyImageRequest()
            
            // 2. 颜色提取 (iOS 17+ / macOS 14+)
            // 注意：如果版本较低，回退到显著性颜色提取
            var colorRequest: VNGenerateColorLabelsRequest?
            if #available(iOS 17.0, macOS 14.0, *) {
                colorRequest = VNGenerateColorLabelsRequest()
            }
            
            let requests: [VNRequest] = [classifyRequest, colorRequest].compactMap { $0 }
            try handler.perform(requests)
            
            // 解析类别
            let topClassifications = classifyRequest.results?
                .filter { $0.confidence > 0.3 }
                .map { $0.identifier.lowercased() } ?? []
            
            let (category, subCategory) = mapToInternalTypes(labels: topClassifications)
            
            // 解析颜色
            var detectedColors: [String] = []
            if #available(iOS 17.0, macOS 14.0, *), let colorResults = colorRequest?.results {
                detectedColors = colorResults.prefix(3).map { $0.label.lowercased() }
            }
            
            return LocalVisionResult(
                category: category,
                subCategory: subCategory,
                colors: mapToInternalColors(labels: detectedColors)
            )
            
        } catch {
            print("❌ [Vision] 识别出错: \(error)")
            return nil
        }
    }
    
    // MARK: - Mapping Logic
    
    private func mapToInternalTypes(labels: [String]) -> (category: String, subCategory: String) {
        // Vision 标签通常很细碎，比如 "t-shirt", "denim", "skirt"
        // 这里的逻辑需要根据 Vision 内置模型的具体标签进行映射
        
        var category = "top"
        var subCategory = ""
        
        // 简单的关键词匹配示例
        for label in labels {
            if label.contains("t-shirt") || label.contains("jersey") {
                category = "top"; subCategory = "tShirt"; break
            } else if label.contains("shirt") || label.contains("blouse") {
                category = "top"; subCategory = "shirt"; break
            } else if label.contains("jean") || label.contains("denim") {
                category = "bottom"; subCategory = "jeans"; break
            } else if label.contains("skirt") {
                category = "dress"; subCategory = "skirt"; break
            } else if label.contains("dress") || label.contains("gown") {
                category = "dress"; subCategory = "dress"; break
            } else if label.contains("jacket") || label.contains("coat") {
                category = "outer"; subCategory = "jacket"; break
            } else if label.contains("sneaker") || label.contains("shoe") {
                category = "shoes"; subCategory = "sneakers"; break
            }
        }
        
        return (category, subCategory)
    }
    
    private func mapToInternalColors(labels: [String]) -> [String] {
        // 将 Vision 的颜色标签映射到我们的 ClothingColor enum
        let validColors = ClothingColor.allCases.map { $0.identifier }
        return labels.compactMap { label in
            validColors.first { label.contains($0) }
        }
    }
}
