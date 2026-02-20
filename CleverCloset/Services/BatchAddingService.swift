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
    @Published var recognitionMode: RecognitionMode = AIConfigManager.shared.defaultRecognitionMode == .ai ? .ai : .local
    
    enum RecognitionMode {
        case ai, local
    }
    
    // 配置
    private let maxConcurrentTasks = 2
    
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
                
                            if localRes.isConfident {
                                result = AIRecognitionResult(
                                    category: localRes.category,
                                    subCategory: localRes.subCategory,
                                    season: ["spring", "summer", "autumn", "winter"],
                                    colors: localRes.colors,
                                    materials: [],
                                    brand: nil,
                                    style: nil,
                                    fit: nil,
                                    occasion: nil,
                                    pattern: nil,
                                    description: "本地 Vision 识别结果",
                                    cutoutImageBase64: nil
                                )
                            } else {
                                // 置信度低，标记为需要 AI 进一步识别
                                result = nil
                            }
                        } else {
                            result = nil
                        }
                    } else {
                        // 使用云端 AI 识别
                        result = await AIRecognitionService.shared.recognizeClothing(image: image)
                    }
                    
                    let processedImage: PlatformImage? = nil
                    return (index, result, processedImage)
                }
            }
            
            for await (index, result, processedImage) in group {
                if let result = result {
                    items[index].result = result
                    items[index].processedImage = processedImage
                    items[index].status = .success
                } else {
                    if self.recognitionMode == .local {
                        items[index].status = .failed("本地识别信心不足，建议手动 AI 识别")
                    } else {
                        items[index].status = .failed("识别失败")
                    }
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
