//
//  SpotlightDelegate.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import CoreSpotlight
import UniformTypeIdentifiers
import SwiftData
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

class SpotlightDelegate {
    static let shared = SpotlightDelegate()
    private let domainIdentifier = "com.clevercloset.items"
    
    private init() {}
    
    /// 为单个衣物项目建立索引
    func indexItem(_ item: ClothingItem) {
        let attributeSet = CSSearchableItemAttributeSet(contentType: .item)
        
        attributeSet.title = item.subCategory ?? item.category ?? "未知衣物"
        attributeSet.contentDescription = "\(item.brand ?? "") | \(item.colors.first ?? "")"
        
        // 缩略图
        if let path = item.imagePath,
           let platformImage = ImageManager.shared.loadImage(relativePath: path) {
            #if os(iOS)
            attributeSet.thumbnailData = platformImage.jpegData(compressionQuality: 0.5)
            #elseif os(macOS)
            attributeSet.thumbnailData = platformImage.tiffRepresentation
            #endif
        }
        
        // 关键词
        var keywords = [item.category, item.subCategory, item.brand, item.colors.first].compactMap { $0 }
        keywords.append(contentsOf: item.materials)
        attributeSet.keywords = keywords
        
        let searchableItem = CSSearchableItem(
            uniqueIdentifier: item.id.uuidString,
            domainIdentifier: domainIdentifier,
            attributeSet: attributeSet
        )
        
        CSSearchableIndex.default().indexSearchableItems([searchableItem]) { error in
            if let error = error {
                print("Spotlight Indexing Error: \(error.localizedDescription)")
            }
        }
    }
    
    /// 移除索引
    func deindexItem(id: String) {
        CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: [id]) { _ in }
    }
    
    /// 重建所有索引 (适合全量同步或迁移)
    @MainActor
    func reindexAll(context: ModelContext) {
        Task {
            let fetchRequest = FetchDescriptor<ClothingItem>()
            do {
                let items = try context.fetch(fetchRequest)
                try await CSSearchableIndex.default().deleteAllSearchableItems()
                
                for item in items {
                    SpotlightDelegate.shared.indexItem(item)
                }
                print("Spotlight: Re-indexed \(items.count) items.")
            } catch {
                print("Spotlight Re-index failed: \(error)")
            }
        }
    }
}
