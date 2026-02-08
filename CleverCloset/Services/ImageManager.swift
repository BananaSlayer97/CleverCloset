//
//  ImageManager.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import AppKit

/// 图片管理服务
/// 负责将图片保存到 Application Support 目录并管理图片文件
class ImageManager {
    
    static let shared = ImageManager()
    
    /// 图片存储目录名称
    private let imageDirectoryName = "ClothingImages"
    
    private init() {
        // 确保图片目录存在
        createImageDirectoryIfNeeded()
    }
    
    // MARK: - 目录管理
    
    /// 获取 Application Support 目录
    private var applicationSupportDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
    }
    
    /// 获取应用专属目录
    private var appDirectory: URL {
        applicationSupportDirectory.appendingPathComponent("CleverCloset")
    }
    
    /// 获取图片存储目录
    var imageDirectory: URL {
        appDirectory.appendingPathComponent(imageDirectoryName)
    }
    
    /// 创建图片目录（如果不存在）
    private func createImageDirectoryIfNeeded() {
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: imageDirectory.path) {
            do {
                try fileManager.createDirectory(at: imageDirectory, withIntermediateDirectories: true)
                print("图片目录已创建: \(imageDirectory.path)")
            } catch {
                print("创建图片目录失败: \(error)")
            }
        }
    }
    
    // MARK: - 图片保存
    
    /// 保存图片到 Application Support 目录
    /// - Parameter image: 要保存的 NSImage
    /// - Returns: 保存的相对路径（相对于 imageDirectory），失败返回 nil
    func saveImage(_ image: NSImage) -> String? {
        // 生成唯一文件名
        let fileName = "\(UUID().uuidString).jpg"
        let fileURL = imageDirectory.appendingPathComponent(fileName)
        
        // 将 NSImage 转换为 JPEG 数据
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            print("图片转换失败")
            return nil
        }
        
        // 保存到文件
        do {
            try jpegData.write(to: fileURL)
            print("图片已保存: \(fileURL.path)")
            return fileName
        } catch {
            print("保存图片失败: \(error)")
            return nil
        }
    }
    
    /// 从 URL 加载图片并保存
    /// - Parameter url: 图片文件 URL
    /// - Returns: 保存的相对路径
    func saveImage(from url: URL) -> String? {
        guard let image = NSImage(contentsOf: url) else {
            print("无法加载图片: \(url)")
            return nil
        }
        return saveImage(image)
    }
    
    // MARK: - 图片加载
    
    /// 获取图片的完整 URL
    /// - Parameter relativePath: 相对路径（文件名）
    /// - Returns: 完整的文件 URL
    func imageURL(for relativePath: String) -> URL {
        imageDirectory.appendingPathComponent(relativePath)
    }
    
    /// 加载图片
    /// - Parameter relativePath: 相对路径（文件名）
    /// - Returns: 加载的 NSImage，失败返回 nil
    func loadImage(relativePath: String) -> NSImage? {
        let url = imageURL(for: relativePath)
        return NSImage(contentsOf: url)
    }
    
    // MARK: - 图片删除
    
    /// 删除图片
    /// - Parameter relativePath: 相对路径（文件名）
    func deleteImage(relativePath: String) {
        let url = imageURL(for: relativePath)
        do {
            try FileManager.default.removeItem(at: url)
            print("图片已删除: \(url.path)")
        } catch {
            print("删除图片失败: \(error)")
        }
    }
}
