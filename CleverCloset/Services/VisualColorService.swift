//
//  VisualColorService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// 智能色彩引擎：负责从图片中提取主导色并提供氛围渲染建议
@MainActor
class VisualColorService {
    static let shared = VisualColorService()
    
    private init() {}
    
    // 简单的内存缓存，避免重复分析同一张图
    private var colorCache: [String: Color] = [:]
    
    /// 从图片路径提取主导色（异步并进行缩放处理以保证性能）
    func extractDominantColor(from path: String) async -> Color {
        if let cached = colorCache[path] {
            return cached
        }
        
        guard let platformImage = ImageManager.shared.loadImage(relativePath: path) else {
            return .clear
        }
        
        // 直接在主线程分析（因为涉及绘图，且 8x8 规模极小，不会阻塞）
        let color = self.analyzeImage(platformImage)
        
        colorCache[path] = color
        return color
    }
    /// 从原图直接提取主导色HEX字符串 (用于自动录入衣物颜色标签)
    func extractDominantColorHex(from image: PlatformImage) async -> String? {
        let rgb = self.analyzeImageRaw(image)
        let r = Int(rgb.r * 255.0)
        let g = Int(rgb.g * 255.0)
        let b = Int(rgb.b * 255.0)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
    
    /// 获取 Color
    private func analyzeImage(_ image: PlatformImage) -> Color {
        let rgb = analyzeImageRaw(image)
        return Color(red: rgb.r, green: rgb.g, blue: rgb.b)
    }
    
    /// 核心算法：对图片进行极低像素缩放，然后计算平均色彩
    private func analyzeImageRaw(_ image: PlatformImage) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
        #if os(macOS)
        // macOS 实现：利用 NSBitmapImageRep
        let targetSize = NSSize(width: 8, height: 8)
        
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(targetSize.width),
            pixelsHigh: Int(targetSize.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return (0, 0, 0) }
        
        let context = NSGraphicsContext(bitmapImageRep: bitmap)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        image.draw(in: NSRect(origin: .zero, size: targetSize),
                   from: .zero,
                   operation: .copy,
                   fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()
        
        var totalR: CGFloat = 0
        var totalG: CGFloat = 0
        var totalB: CGFloat = 0
        let pixelCount = Int(targetSize.width * targetSize.height)
        
        for y in 0..<Int(targetSize.height) {
            for x in 0..<Int(targetSize.width) {
                if let color = bitmap.colorAt(x: x, y: y) {
                    totalR += color.redComponent
                    totalG += color.greenComponent
                    totalB += color.blueComponent
                }
            }
        }
        
        let avgR = totalR / CGFloat(pixelCount)
        let avgG = totalG / CGFloat(pixelCount)
        let avgB = totalB / CGFloat(pixelCount)
        
        return (avgR, avgG, avgB)
        
        #else
        // iOS 实现：利用 CoreGraphics
        let targetSize = CGSize(width: 8, height: 8)
        
        UIGraphicsBeginImageContextWithOptions(targetSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: targetSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        guard let cgImage = resizedImage?.cgImage,
              let data = cgImage.dataProvider?.data,
              let ptr = CFDataGetBytePtr(data) else {
            return (0, 0, 0)
        }
        
        var totalR: CGFloat = 0
        var totalG: CGFloat = 0
        var totalB: CGFloat = 0
        let pixelCount = Int(targetSize.width * targetSize.height)
        
        // 假设是 RGBA 格式
        let bytesPerPixel = 4
        
        for i in 0..<pixelCount {
            let offset = i * bytesPerPixel
            totalR += CGFloat(ptr[offset]) / 255.0
            totalG += CGFloat(ptr[offset + 1]) / 255.0
            totalB += CGFloat(ptr[offset + 2]) / 255.0
        }
        
        let avgR = totalR / CGFloat(pixelCount)
        let avgG = totalG / CGFloat(pixelCount)
        let avgB = totalB / CGFloat(pixelCount)
        
        return (avgR, avgG, avgB)
        #endif
    }
    
    /// 为玻璃材质提供建议的 Tint 色（增加适当的透明度和混合）
    func getAtmosphereTint(for color: Color, isDark: Bool) -> Color {
        if color == .clear { return .clear }
        
        // 根据深浅色模式调整氛围色彩的强度
        let opacity = isDark ? 0.15 : 0.1
        return color.opacity(opacity)
    }
}
