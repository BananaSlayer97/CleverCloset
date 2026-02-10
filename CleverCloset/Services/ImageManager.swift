//
//  ImageManager.swift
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

/// 异步图片管理服务 (Actor)
/// 负责将图片保存到 Application Support 目录并管理图片文件
/// 使用 Actor 确保线程安全，使用 NSCache 实现内存缓存
actor ImageManager {
    
    static let shared = ImageManager()
    
    /// 图片存储目录名称
    private let imageDirectoryName = "ClothingImages"
    
    /// 内存缓存
    private let imageCache = NSCache<NSString, PlatformImage>()
    
    private init() {
        // 设置缓存限制: 最多 100 张图片或 50MB
        imageCache.countLimit = 100
        imageCache.totalCostLimit = 50 * 1024 * 1024
        
        // 确保图片目录存在
        createImageDirectoryIfNeeded()
    }
    
    // MARK: - 目录管理
    
    /// 获取 Application Support 目录
    private nonisolated var applicationSupportDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
    }
    
    /// 获取应用专属目录
    private nonisolated var appDirectory: URL {
        applicationSupportDirectory.appendingPathComponent("CleverCloset")
    }
    
    /// 获取图片存储目录
    nonisolated var imageDirectory: URL {
        appDirectory.appendingPathComponent(imageDirectoryName)
    }
    
    /// 创建图片目录（如果不存在）
    nonisolated private func createImageDirectoryIfNeeded() {
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: imageDirectory.path) {
            do {
                try fileManager.createDirectory(at: imageDirectory, withIntermediateDirectories: true)
                #if DEBUG
                print("图片目录已创建: \(imageDirectory.path)")
                #endif
            } catch {
                Task {
                    await ErrorHandler.shared.handle(error, context: "创建图片目录")
                }
            }
        }
    }
    
    // MARK: - 图片保存
    
    /// 异步保存图片到 Application Support 目录
    /// - Parameter image: 要保存的 NSImage
    /// - Returns: 保存的相对路径（相对于 imageDirectory），失败返回 nil
    func saveImage(_ image: PlatformImage) async -> String? {
        // 生成唯一文件名
        let fileName = "\(UUID().uuidString).jpg"
        let fileURL = imageDirectory.appendingPathComponent(fileName)
        
        // 将 PlatformImage 转换为 JPEG 数据
        #if os(macOS)
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            #if DEBUG
            print("图片转换失败")
            #endif
            return nil
        }
        #else
        guard let jpegData = image.jpegData(compressionQuality: 0.8) else {
            return nil
        }
        #endif
        
        // 保存到文件
        do {
            try jpegData.write(to: fileURL)
            
            // 缓存图片
            imageCache.setObject(image, forKey: fileName as NSString, cost: jpegData.count)
            
            #if DEBUG
            print("图片已保存: \(fileURL.path)")
            #endif
            return fileName
        } catch {
            await ErrorHandler.shared.handle(AppError.imageSaveFailed(error), context: "保存图片")
            return nil
        }
    }
    
    /// 同步保存图片（兼容旧代码）
    nonisolated func saveImage(_ image: PlatformImage) -> String? {
        // 生成唯一文件名
        let fileName = "\(UUID().uuidString).jpg"
        let fileURL = imageDirectory.appendingPathComponent(fileName)
        
        // 将 PlatformImage 转换为 JPEG 数据
        #if os(macOS)
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            return nil
        }
        #else
        guard let jpegData = image.jpegData(compressionQuality: 0.8) else {
            return nil
        }
        #endif
        
        // 保存到文件
        do {
            try jpegData.write(to: fileURL)
            return fileName
        } catch {
            return nil
        }
    }
    
    /// 从 URL 加载图片并保存
    /// - Parameter url: 图片文件 URL
    /// - Returns: 保存的相对路径
    nonisolated func saveImage(from url: URL) -> String? {
        #if os(macOS)
        guard let image = NSImage(contentsOf: url) else { return nil }
        #else
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        #endif
        return saveImage(image)
    }
    
    // MARK: - 图片加载
    
    /// 获取图片的完整 URL
    /// - Parameter relativePath: 相对路径（文件名）
    /// - Returns: 完整的文件 URL
    nonisolated func imageURL(for relativePath: String) -> URL {
        imageDirectory.appendingPathComponent(relativePath)
    }
    
    /// 异步加载图片（带缓存）
    /// - Parameter relativePath: 相对路径（文件名）
    /// - Returns: 加载的 NSImage，失败返回 nil
    func loadImageAsync(relativePath: String) async -> PlatformImage? {
        // 1. 检查缓存
        if let cached = imageCache.object(forKey: relativePath as NSString) {
            return cached
        }
        
        // 2. 从磁盘加载
        let url = imageURL(for: relativePath)
        #if os(macOS)
        guard let image = NSImage(contentsOf: url) else { return nil }
        // 3. 存入缓存
        if let tiffData = image.tiffRepresentation {
            imageCache.setObject(image, forKey: relativePath as NSString, cost: tiffData.count)
        }
        #else
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        // 3. 存入缓存
        if let jpegData = image.jpegData(compressionQuality: 1.0) {
            imageCache.setObject(image, forKey: relativePath as NSString, cost: jpegData.count)
        }
        #endif
        
        return image
    }
    
    /// 同步加载图片（兼容旧代码，无缓存）
    nonisolated func loadImage(relativePath: String) -> PlatformImage? {
        let url = imageURL(for: relativePath)
        #if os(macOS)
        return NSImage(contentsOf: url)
        #else
        return UIImage(contentsOfFile: url.path)
        #endif
    }
    
    // MARK: - 图片删除
    
    /// 删除图片
    /// - Parameter relativePath: 相对路径（文件名）
    func deleteImage(relativePath: String) async {
        // 从缓存移除
        imageCache.removeObject(forKey: relativePath as NSString)
        
        // 从磁盘删除
        let url = imageURL(for: relativePath)
        do {
            try FileManager.default.removeItem(at: url)
            #if DEBUG
            print("图片已删除: \(url.path)")
            #endif
        } catch {
            await ErrorHandler.shared.handle(AppError.imageDeleteFailed(error), context: "删除图片")
        }
    }
    
    /// 同步删除图片（兼容旧代码）
    nonisolated func deleteImage(relativePath: String) {
        let url = imageURL(for: relativePath)
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            // 静默失败
        }
    }
    
    // MARK: - 缓存管理
    
    /// 清空图片缓存
    func clearCache() {
        imageCache.removeAllObjects()
    }
    
    /// 预加载图片到缓存
    func preloadImages(relativePaths: [String]) async {
        for path in relativePaths {
            _ = await loadImageAsync(relativePath: path)
        }
    }
}
