//
//  BackupService.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import Foundation
import CoreData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// 备份服务
/// 负责将应用数据和图片资源打包导出与恢复
class BackupService {
    
    static let shared = BackupService()
    private init() {}
    
    // MARK: - 数据结构
    
    /// 备份数据模型 (Codable)
    struct BackupData: Codable {
        let version: Int
        let timestamp: Date
        let items: [BackupClothingItem]
        let records: [BackupOutfitRecord]
    }
    
    struct BackupClothingItem: Codable {
        let id: UUID
        let imageData: Data?
        let imagePath: String?
        let brand: String?
        let category: String?
        let subCategory: String?
        let colorsData: [String]?
        let materialsData: [String]?
        let price: Double
        let purchaseDate: Date?
        let seasonsData: [String]?
        let wearCount: Int64
        let lastWornAt: Date?
        let createdAt: Date?
    }
    
    struct BackupOutfitRecord: Codable {
        let id: UUID
        let date: Date
        let note: String?
        let itemIDs: [UUID] // 关联的衣物 ID
    }
    
    // MARK: - 导出
    
    /// 导出备份文件 (FileWrapper)
    /// - Returns: 文件目录的 FileWrapper
    func exportBackup() throws -> FileWrapper {
        let context = PersistenceController.shared.container.viewContext
        
        // 1. 获取所有数据
        let itemsRequest: NSFetchRequest<ClothingItem> = ClothingItem.fetchRequest()
        let items = try context.fetch(itemsRequest)
        
        let recordsRequest: NSFetchRequest<OutfitRecord> = OutfitRecord.fetchRequest()
        let records = try context.fetch(recordsRequest)
        
        // 2. 转换为 Backup DTOs
        let backupItems = items.map { item in
            BackupClothingItem(
                id: item.id ?? UUID(),
                imageData: nil,
                imagePath: item.imagePath,
                brand: item.brand,
                category: item.category,
                subCategory: item.subCategory,
                colorsData: item.colors,
                materialsData: item.materials,
                price: item.price,
                purchaseDate: item.purchaseDate,
                seasonsData: item.season,
                wearCount: Int64(item.wearCount),
                lastWornAt: item.lastWornAt,
                createdAt: item.createdAt
            )
        }
        
        let backupRecords = records.map { record in
            BackupOutfitRecord(
                id: record.id ?? UUID(),
                date: record.date ?? Date(),
                note: record.note,
                itemIDs: (record.items as? Set<ClothingItem>)?.compactMap { $0.id } ?? []
            )
        }
        
        let backupData = BackupData(
            version: 1,
            timestamp: Date(),
            items: backupItems,
            records: backupRecords
        )
        
        // 3. 序列化 JSON
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        let jsonData = try encoder.encode(backupData)
        
        // 4. 创建 Root FileWrapper (Directory)
        let rootWrapper = FileWrapper(directoryWithFileWrappers: [:])
        
        // 添加 JSON 数据文件
        let jsonWrapper = FileWrapper(regularFileWithContents: jsonData)
        jsonWrapper.preferredFilename = "data.json"
        rootWrapper.addFileWrapper(jsonWrapper)
        
        // 5. 添加图片资源
        let imagesWrapper = FileWrapper(directoryWithFileWrappers: [:])
        imagesWrapper.preferredFilename = "images"
        rootWrapper.addFileWrapper(imagesWrapper)
        
        let imageManager = ImageManager.shared
        // 注意：ImageManager 是 actor，这里使用 await 需要上下文。
        // 但 core data 是同步的。即使 ImageManager 是 actor，我们也可以直接访问文件系统。
        // 为了简单和性能，我们直接读取 Application Support 下的图片目录。
        let imageDir = imageManager.imageDirectory
        let fileManager = FileManager.default
        
        if let fileURLs = try? fileManager.contentsOfDirectory(at: imageDir, includingPropertiesForKeys: nil) {
            for url in fileURLs {
                if let data = try? Data(contentsOf: url) {
                    let fileWrapper = FileWrapper(regularFileWithContents: data)
                    fileWrapper.preferredFilename = url.lastPathComponent
                    imagesWrapper.addFileWrapper(fileWrapper)
                }
            }
        }
        
        return rootWrapper
    }
    
    // MARK: - 恢复
    
    /// 从文件恢复 (合并模式)
    /// - Parameter url: 备份文件 URL (目录)
    func restoreBackup(from url: URL) async throws {
        // 1. 读取 FileWrapper
        let rootWrapper = try FileWrapper(url: url, options: [])
        
        guard let fileWrappers = rootWrapper.fileWrappers,
              let jsonWrapper = fileWrappers["data.json"],
              let jsonData = jsonWrapper.regularFileContents else {
            throw AppError.unknown(NSError(domain: "BackupService", code: 1, userInfo: [NSLocalizedDescriptionKey: "无效的备份文件结构"]))
        }
        
        // 2. 解析 JSON
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backupData = try decoder.decode(BackupData.self, from: jsonData)
        
        let context = PersistenceController.shared.container.newBackgroundContext()
        
        try await context.perform {
            // 3. 恢复衣物 (使用 Upsert 逻辑)
            // 先获取所有现有 ID 映射
            let existingItemsRequest: NSFetchRequest<ClothingItem> = ClothingItem.fetchRequest()
            let existingItems = try context.fetch(existingItemsRequest)
            var itemMap = Dictionary(uniqueKeysWithValues: existingItems.compactMap { ($0.id, $0) })
            
            for backupItem in backupData.items {
                let item: ClothingItem
                if let existing = itemMap[backupItem.id] {
                    item = existing
                } else {
                    item = ClothingItem(context: context)
                    item.id = backupItem.id
                    itemMap[backupItem.id] = item
                }
                
                // 更新属性
                item.imagePath = backupItem.imagePath
                item.brand = backupItem.brand
                item.category = backupItem.category
                item.subCategory = backupItem.subCategory
                // 兼容旧数据
                item.colors = backupItem.colorsData ?? []
                item.materials = backupItem.materialsData ?? []
                item.price = backupItem.price
                item.purchaseDate = backupItem.purchaseDate
                item.season = backupItem.seasonsData ?? []
                item.wearCount = Int32(backupItem.wearCount)
                item.lastWornAt = backupItem.lastWornAt
                item.createdAt = backupItem.createdAt
            }
            
            // 4. 恢复穿搭记录
            // 先获取现有记录 ID
            let existingRecordsRequest: NSFetchRequest<OutfitRecord> = OutfitRecord.fetchRequest()
            let existingRecords = try context.fetch(existingRecordsRequest)
            let recordMap = Dictionary(uniqueKeysWithValues: existingRecords.compactMap { ($0.id, $0) })
            
            for backupRecord in backupData.records {
                let record: OutfitRecord
                if let existing = recordMap[backupRecord.id] {
                    record = existing
                } else {
                    record = OutfitRecord(context: context)
                    record.id = backupRecord.id
                }
                
                record.date = backupRecord.date
                record.note = backupRecord.note
                
                // 重建关系
                let relatedItems = backupRecord.itemIDs.compactMap { itemMap[$0] }
                record.items = NSSet(array: relatedItems)
            }
            
            // 5. 保存数据
            if context.hasChanges {
                try context.save()
            }
        }
        
        // 6. 恢复图片资源
        if let imagesWrapper = fileWrappers["images"],
           let imageWrappers = imagesWrapper.fileWrappers {
            let imageManager = ImageManager.shared
            // 这里我们无法直接写 actor 的内部目录，必须调用 actor 方法或直接写文件系统
            // 由于 ImageManager 是 actor，我们调用它的 saveImage(from:) 或者直接写文件
            // 直接写文件最快，因为我们已经知道相对路径
            
            let destDir = imageManager.imageDirectory
            let fileManager = FileManager.default
            
            for (filename, wrapper) in imageWrappers {
                if let data = wrapper.regularFileContents {
                    let destURL = destDir.appendingPathComponent(filename)
                    if !fileManager.fileExists(atPath: destURL.path) {
                        try? data.write(to: destURL)
                    }
                }
            }
        }
    }
}
