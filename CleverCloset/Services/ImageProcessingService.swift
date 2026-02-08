//
//  ImageProcessingService.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

/// 图片处理服务 (AI 抠图)
actor ImageProcessingService {
    static let shared = ImageProcessingService()
    
    enum ProcessingError: LocalizedError {
        case invalidImage
        case processingFailed(String)
        case visionError(Error)
        case ciContextError
        
        var errorDescription: String? {
            switch self {
            case .invalidImage: return "无效的图片数据"
            case .processingFailed(let msg): return "处理失败: \(msg)"
            case .visionError(let error): return "Vision 错误: \(error.localizedDescription)"
            case .ciContextError: return "CIContext 创建失败"
            }
        }
    }
    
    /// 移除图片背景
    /// - Parameter inputImage: 输入的 NSImage
    /// - Returns: 去除背景后的 NSImage
    func removeBackground(from inputImage: NSImage) async throws -> NSImage {
        // 1. 转换为 CGImage
        guard let cgImage = inputImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ProcessingError.invalidImage
        }
        
        // 2. 创建请求处理器
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        // 3. 创建主体分割请求
        let request = VNGenerateForegroundInstanceMaskRequest()
        
        do {
            // 4. 执行请求
            try requestHandler.perform([request])
            
            // 5. 获取结果
            guard let result = request.results?.first else {
                throw ProcessingError.processingFailed("未检测到主体")
            }
            
            // 6. 获取遮罩 (CVPixelBuffer)
            let maskPixelBuffer = try result.generateMaskedImage(ofInstances: result.allInstances, from: requestHandler, croppedToInstancesExtent: false)
            
            // 7. 合成图片 (Core Image)
            let maskedImage = try applyMask(maskPixelBuffer, to: cgImage)
            
            // 8. 自动裁剪透明区域
            let trimmedImage = try trimTransparentPixels(from: maskedImage)
            
            // 9. 添加轻微投影以提升质感 (可选)
            // return try applyShadow(to: trimmedImage)
            return trimmedImage
            
        } catch {
            throw ProcessingError.visionError(error)
        }
    }
    
    /// 将遮罩应用到原图
    private func applyMask(_ maskPixelBuffer: CVPixelBuffer, to originalCGImage: CGImage) throws -> NSImage {
        let originalCIImage = CIImage(cgImage: originalCGImage)
        let maskCIImage = CIImage(cvPixelBuffer: maskPixelBuffer)
        
        // 调整遮罩大小以匹配原图 (Vision 生成的遮罩可能尺寸不同)
        let scaleX = originalCIImage.extent.width / maskCIImage.extent.width
        let scaleY = originalCIImage.extent.height / maskCIImage.extent.height
        let scaledMask = maskCIImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        // 使用混合滤镜 (Blend With Mask)
        let filter = CIFilter.blendWithMask()
        filter.inputImage = originalCIImage
        filter.maskImage = scaledMask
        filter.backgroundImage = CIImage.empty() // 透明背景
        
        guard let outputCIImage = filter.outputImage else {
            throw ProcessingError.processingFailed("滤镜合成失败")
        }
        
        // 渲染回 NSImage
        let context = CIContext()
        guard let outputCGImage = context.createCGImage(outputCIImage, from: outputCIImage.extent) else {
            throw ProcessingError.processingFailed("渲染输出失败")
        }
        
        return NSImage(cgImage: outputCGImage, size: NSSize(width: outputCGImage.width, height: outputCGImage.height))
    }
    
    /// 自动裁剪透明像素
    private func trimTransparentPixels(from image: NSImage) throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ProcessingError.invalidImage
        }
        
        // 创建 CIContext
        let context = CIContext()
        let ciImage = CIImage(cgImage: cgImage)
        
        // 1. 获取非透明区域的边界
        // 使用 CIAreaOfUseFilter (macOS 14+) 或手动计算
        // 这里使用简单的 ROI 计算方法：将 Alpha 通道投影
        
        // 创建一个滤镜来提取 Alpha 非 0 的区域
        // 更简单的做法：CIImage 的 extent 属性在经过某些滤镜处理后可能包含透明区域，
        // 但如果我们使用 crop filter 配合 row/column 扫描会比较慢。
        // 这里使用 CoreGraphics 遍历来实现最精确的裁剪 (性能消耗稍大，但对于单张图片可接受)
        
        return cropTransparent(cgImage: cgImage) ?? image
    }
    
    private func cropTransparent(cgImage: CGImage) -> NSImage? {
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        let bitsPerComponent = 8
        
        var data = [UInt8](repeating: 0, count: width * height * bytesPerPixel)
        
        guard let context = CGContext(
            data: &data,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else { return nil }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        var minX = width
        var minY = height
        var maxX = 0
        var maxY = 0
        var found = false
        
        // 遍历像素寻找非透明区域边界
        // 优化：可以跳步扫描
        for y in 0..<height {
            for x in 0..<width {
                let pixelIndex = (y * width + x) * bytesPerPixel
                let alpha = data[pixelIndex + 3]
                
                if alpha > 10 { // 阈值，容忍一点杂噪
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                    found = true
                }
            }
        }
        
        if !found { return nil }
        
        // 增加一点 Padding
        let padding = 20
        minX = max(0, minX - padding)
        minY = max(0, minY - padding)
        maxX = min(width, maxX + padding)
        maxY = min(height, maxY + padding)
        
        let rect = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        
        guard let croppedCGImage = cgImage.cropping(to: rect) else { return nil }
        
        return NSImage(cgImage: croppedCGImage, size: NSSize(width: rect.width, height: rect.height))
    }
}
