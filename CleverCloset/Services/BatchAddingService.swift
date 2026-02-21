//
//  BatchAddingService.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
import Combine
import SwiftData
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
                
                group.addTask {
                    var result: AIRecognitionResult?
                    
                    let dominantColor = await VisualColorService.shared.extractDominantColorHex(from: image)
                    
                    let localRes = await LocalVisionService.shared.recognize(image: image)
                    if let localRes = localRes {
                        let confident = await MainActor.run { localRes.isConfident }
                        if confident {
                            let category = await MainActor.run { localRes.category }
                            let subCategory = await MainActor.run { localRes.subCategory }
                            let colors = await MainActor.run { localRes.colors }
                            
                            result = AIRecognitionResult(
                                category: category,
                                subCategory: subCategory,
                                season: ["spring", "summer", "autumn", "winter"],
                                colors: colors + (dominantColor != nil ? [dominantColor!] : []),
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
                            // 置信度低，标记为需要 AI 进一步识别或者失败
                            result = nil
                        }
                    } else {
                        result = nil
                    }
                    
                    // 如果本地识别失败且当前模式允许，这里本可以调用云端 AI，
                    // 但原逻辑中我们只保留了识别失败的状态，或者在此处强制云端识别。
                    // 默认兼容原来的简单 fallback：
                    if result == nil {
                        // 使用云端 AI 识别 (假设允许 fallback)
                        result = await AIRecognitionService.shared.recognizeClothing(image: image)
                    }
                    
                    // 追加主色调到最终结果
                    if var finalResult = result, let hex = dominantColor {
                        var updatedColors = finalResult.colors ?? []
                        if !updatedColors.contains(hex) {
                            updatedColors.append(hex)
                        }
                        finalResult.colors = updatedColors
                        result = finalResult
                    }
                    
                    // 目前批量不包含后台抠图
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
    
    /// 保存所有成功的项目到 SwiftData
    func saveAll(in context: ModelContext) {
        let successfulItems = items.filter { $0.status == .success }
        if successfulItems.isEmpty { return }
        
        isProcessing = true
        
        Task {
            // 1. 在后台并发处理图片保存（最耗时的 I/O 操作）
            var processedData: [(BatchImportItem, String?)] = []
            for item in successfulItems {
                let imageToSave = item.processedImage ?? item.originalImage
                // 使用异步版本的 saveImage 避免阻塞
                let path = await ImageManager.shared.saveImage(imageToSave)
                processedData.append((item, path))
            }
            
            // 2. 将数据写入 SwiftData context
            await MainActor.run {
                for (item, path) in processedData {
                    guard let result = item.result else { continue }
                    
                    let newItem = ClothingItem(
                        imagePath: path,
                        category: item.manualCategory ?? result.category,
                        subCategory: item.manualSubCategory ?? result.subCategory,
                        brand: result.brand,
                        createdAt: Date(),
                        colorsData: result.colors,
                        materialsData: result.materials,
                        seasonData: result.season
                    )
                    
                    context.insert(newItem)
                    Task { await SpotlightService.shared.indexItem(newItem) }
                }
                
                try? context.save()
                
                // 3. 更新 UI 状态
                self.items.removeAll { $0.status == .success }
                self.isProcessing = false
            }
        }
    }
}
