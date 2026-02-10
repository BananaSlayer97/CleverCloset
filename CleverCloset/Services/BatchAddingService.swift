//
//  BatchAddingService.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
import Combine
import CoreData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

enum BatchItemStatus: Equatable {
    case pending
    case processing
    case success
    case failed(String)
}

struct BatchImportItem: Identifiable, Equatable {
    let id = UUID()
    let originalImage: PlatformImage
    var processedImage: PlatformImage? // 去背后的图
    var status: BatchItemStatus = .pending
    var result: AIRecognitionResult?
    
    // 允许用户手动修正的数据
    var manualCategory: String?
    var manualSubCategory: String?
    
    static func == (lhs: BatchImportItem, rhs: BatchImportItem) -> Bool {
        lhs.id == rhs.id && lhs.status == rhs.status
    }
}

@MainActor
class BatchAddingService: ObservableObject {
    static let shared = BatchAddingService()
    
    @Published var items: [BatchImportItem] = []
    @Published var isProcessing = false
    
    // 配置
    private let maxConcurrentTasks = 2
    @Published var shouldRemoveBackground = false
    
    private init() {}
    
    /// 添加图片到队列
    func addImages(from urls: [URL]) {
        for url in urls {
            #if os(macOS)
            if let image = NSImage(contentsOf: url) {
                let item = BatchImportItem(originalImage: image)
                items.append(item)
            }
            #else
            if let image = UIImage(contentsOfFile: url.path) {
                let item = BatchImportItem(originalImage: image)
                items.append(item)
            }
            #endif
        }
        processQueue()
    }
    
    /// 添加单张图片 (用于剪贴板导入)
    func addImage(_ image: PlatformImage) {
        let item = BatchImportItem(originalImage: image)
        items.append(item)
        processQueue()
    }
    
    /// 开始处理队列
    func processQueue() {
        guard !isProcessing else { return }
        isProcessing = true
        
        Task {
            await processNextBatch()
        }
    }
    
    private func processNextBatch() async {
        // 查找待处理的项目
        let pendingIndices = items.indices.filter { items[$0].status == .pending }
        
        if pendingIndices.isEmpty {
            isProcessing = false
            return
        }
        
        // 取出下一批 (控制并发)
        let batchIndices = pendingIndices.prefix(maxConcurrentTasks)
        
        await withTaskGroup(of: (Int, AIRecognitionResult?, PlatformImage?).self) { group in
            for index in batchIndices {
                // 标记为处理中
                items[index].status = .processing
                let image = items[index].originalImage
                
                group.addTask {
                    // 1. 并发执行 AI 识别
                    let result = await AIRecognitionService.shared.recognizeClothing(image: image)
                    
                    // 2. 并发执行去背
                    var processedImage: PlatformImage?
                    if await BatchAddingService.shared.shouldRemoveBackground {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                        processedImage = try? await ImageProcessingService.shared.removeBackground(from: image)
                    }
                    
                    return (index, result, processedImage)
                }
            }
            
            for await (index, result, processedImage) in group {
                if let result = result {
                    items[index].result = result
                    // 如果去背成功，更新图片；否则保留原图
                    items[index].processedImage = processedImage
                    items[index].status = .success
                } else {
                    items[index].status = .failed("识别失败")
                }
            }
        }
        
        // 继续处理下一批
        await processNextBatch()
    }
    
    /// 移除项目
    func removeItem(at index: Int) {
        guard items.indices.contains(index) else { return }
        items.remove(at: index)
    }
    
    func clearAll() {
        items.removeAll()
        isProcessing = false
    }
    
    /// 保存所有成功的项目到 Core Data
    func saveAll(in context: NSManagedObjectContext) {
        let successfulItems = items.filter { $0.status == .success }
        
        for item in successfulItems {
            guard let result = item.result else { continue }
            
            let newItem = ClothingItem.create(in: context)
            
            // 保存图片
            // 优先使用去背后的图，如果没有则用原图
            let imageToSave = item.processedImage ?? item.originalImage
            if let relativePath = ImageManager.shared.saveImage(imageToSave) {
                newItem.imagePath = relativePath
            }
            
            // 应用 AI 结果
            newItem.category = item.manualCategory ?? result.category
            newItem.subCategory = item.manualSubCategory ?? result.subCategory
            newItem.season = result.season // 数组直接赋值
            newItem.colors = result.colors
            newItem.materials = result.materials
            newItem.brand = result.brand
            
            // 其他默认值
            newItem.createdAt = Date()
            newItem.wearCount = 0
            
            // 建立 Spotlight 索引
            SpotlightDelegate.shared.indexItem(newItem)
        }
        
        try? context.save()
        
        // 移除已保存的项目 (仅移除成功的)
        items.removeAll { $0.status == .success }
        isProcessing = false
    }
}
