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
    let confidence: Float
    var isConfident: Bool { confidence > 0.6 }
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
        
        return await Task.detached(priority: .userInitiated) { () -> LocalVisionResult? in
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            do {
                // 1. 类别识别 (iOS 13.0+, macOS 10.15+)
                let classifyRequest = VNClassifyImageRequest()
                
                // 执行请求
                try handler.perform([classifyRequest])
            
            // 解析类别
            let topClassifications = classifyRequest.results?
                .filter { $0.confidence > 0.3 }
                .map { $0.identifier.lowercased() } ?? []
            
            let (category, subCategory) = self.mapToInternalTypes(labels: topClassifications)
            
            // 计算平均置信度 (取前三个主要标签)
            let confidence = classifyRequest.results?.prefix(3).map { $0.confidence }.reduce(0, +) ?? 0
            let avgConfidence = classifyRequest.results?.prefix(3).isEmpty == false ? confidence / Float(min(3, classifyRequest.results?.count ?? 1)) : 0
            
            // 2. 颜色提取：对于兼容性考虑，我们暂时使用中心点颜色采样
            let detectedColors = self.sampleDominantColor(from: cgImage)
            
            return LocalVisionResult(
                category: category,
                subCategory: subCategory,
                colors: detectedColors,
                confidence: avgConfidence
            )
            
            } catch {
                print("❌ [Vision] 识别出错: \(error)")
                return nil
            }
        }.value
    }
    
    // MARK: - Mapping Logic
    
    nonisolated private func mapToInternalTypes(labels: [String]) -> (category: String, subCategory: String) {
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
    
    nonisolated private func mapToInternalColors(labels: [String]) -> [String] {
        let validColors = ClothingColor.allCases.map { $0.identifier }
        return labels.compactMap { label in
            validColors.first { label.contains($0) || $0.contains(label) }
        }
    }
    
    /// 简单的颜色采样：从图片中心区域提取主导色
    nonisolated private func sampleDominantColor(from cgImage: CGImage) -> [String] {
        let width = cgImage.width
        let height = cgImage.height
        let centerX = width / 2
        let centerY = height / 2
        
        // 采样一个小区域 (比如 10x10)
        let sampleSize = 10
        let rect = CGRect(x: centerX - sampleSize/2, y: centerY - sampleSize/2, width: sampleSize, height: sampleSize)
        
        let _ = cgImage.cropping(to: rect) // Avoid unused warning
        
        // 此处简化处理：直接返回最接近的颜色标识符
        // 实际开发中可以引入更复杂的颜色聚类算法
        // 对于这个示例，我们先返回一个占位颜色映射，或者根据识别分类推测
        return [] // 暂时返回空，等待以后完善颜色聚类逻辑
    }
}
