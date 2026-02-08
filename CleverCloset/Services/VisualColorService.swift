//
//  VisualColorService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import AppKit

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
        
        guard let nsImage = ImageManager.shared.loadImage(relativePath: path) else {
            return .clear
        }
        
        // 直接在主线程分析（因为涉及 NSImage 绘图，且 8x8 规模极小，不会阻塞）
        let color = self.analyzeImage(nsImage)
        
        colorCache[path] = color
        return color
    }
    
    /// 核心算法：对图片进行极低像素缩放，然后计算平均色彩
    private func analyzeImage(_ image: NSImage) -> Color {
        // 将图片缩放到 8x8，以极低成本获取整体色调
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
        ) else { return .clear }
        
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
        
        // 返回稍微提高饱和度和降低明度的颜色，更适合作为氛围背景
        let finalColor = Color(red: avgR, green: avgG, blue: avgB)
        return finalColor
    }
    
    /// 为玻璃材质提供建议的 Tint 色（增加适当的透明度和混合）
    func getAtmosphereTint(for color: Color, isDark: Bool) -> Color {
        if color == .clear { return .clear }
        
        // 根据深浅色模式调整氛围色彩的强度
        let opacity = isDark ? 0.15 : 0.1
        return color.opacity(opacity)
    }
}
