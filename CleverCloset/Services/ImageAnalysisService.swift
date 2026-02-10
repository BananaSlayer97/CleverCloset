//
//  ImageAnalysisService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

/// 智能图像分析服务：负责从图像中提取高级特征（色盘、物体分类等）
class ImageAnalysisService {
    static let shared = ImageAnalysisService()
    
    private init() {}
    
    struct ColorPalette {
        let primary: Color
        let secondary: Color
        let background: Color
    }
    
    /// 从图片中提取调色盘（主色、辅助色、背景色）
    func extractColorPalette(from image: PlatformImage) async -> ColorPalette {
        // 简化实现：使用 k-means 或简单的像素采样
        // 这里为了演示，我们复用之前的平均色逻辑作为主色，并计算补色作为辅助色
        
        let primaryInfo = self.calculateAverageColor(image)
        let primaryColor = Color(red: primaryInfo.r, green: primaryInfo.g, blue: primaryInfo.b)
        
        // 简单的补色算法
        let secondaryColor = Color(red: 1.0 - primaryInfo.r, green: 1.0 - primaryInfo.g, blue: 1.0 - primaryInfo.b)
        
        // 背景色通常取边缘颜色或者浅色版本
        let background = primaryColor.opacity(0.1)
        
        return ColorPalette(primary: primaryColor, secondary: secondaryColor, background: background)
    }
    
    // 简单的平均色计算 (参考 VisualColorService)
    private func calculateAverageColor(_ image: PlatformImage) -> (r: Double, g: Double, b: Double) {
        #if os(macOS)
            let targetSize = NSSize(width: 40, height: 40)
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
            ) else { return (0.5, 0.5, 0.5) }
            
            let context = NSGraphicsContext(bitmapImageRep: bitmap)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            image.draw(in: NSRect(origin: .zero, size: targetSize))
            NSGraphicsContext.restoreGraphicsState()
        
            // 简单采样中心点
            let centerColor = bitmap.colorAt(x: 20, y: 20)
            return (Double(centerColor?.redComponent ?? 0.5), Double(centerColor?.greenComponent ?? 0.5), Double(centerColor?.blueComponent ?? 0.5))
        #else
            let targetSize = CGSize(width: 40, height: 40)
            let renderer = UIGraphicsImageRenderer(size: targetSize)
            let resized = renderer.image { ctx in
                image.draw(in: CGRect(origin: .zero, size: targetSize))
            }
            
            guard let cgImage = resized.cgImage,
                  let data = cgImage.dataProvider?.data,
                  let ptr = CFDataGetBytePtr(data) else { return (0.5, 0.5, 0.5) }
            
            let offset = (20 * 40 + 20) * 4
            let r = Double(ptr[offset]) / 255.0
            let g = Double(ptr[offset + 1]) / 255.0
            let b = Double(ptr[offset + 2]) / 255.0
            return (r, g, b)
        #endif
    }
}
