//
//  SpotlightService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/20.
//

import Foundation
import CoreSpotlight

@MainActor
class SpotlightService {
    static let shared = SpotlightService()
    
    private init() {}
    
    func indexItem(_ item: ClothingItem) async {
        let attributeSet = CSSearchableItemAttributeSet(contentType: .item)
        
        // Assemble Title
        let categoryName = ClothingCategory.from(identifier: item.category ?? "")?.displayName ?? "单品"
        let subCategoryName = ClothingSubCategory.from(identifier: item.subCategory ?? "")?.displayName ?? item.subCategory ?? ""
        let brandName = item.brand ?? ""
        
        var titleParts: [String] = []
        if !brandName.isEmpty { titleParts.append(brandName) }
        titleParts.append(subCategoryName.isEmpty ? categoryName : subCategoryName)
        
        attributeSet.title = titleParts.joined(separator: " ")
        
        // Description
        if let desc = item.aiDescription, !desc.isEmpty {
            attributeSet.contentDescription = desc
        } else {
            let colors = item.colors.compactMap { ClothingColor.from(identifier: $0)?.displayName }.joined(separator: " ")
            let seasons = item.season.compactMap { Season.from(identifier: $0)?.displayName }.joined(separator: " ")
            attributeSet.contentDescription = "\(categoryName) • \(colors) • \(seasons)"
        }
        
        // Thumbnail
        if let path = item.imagePath {
            let url = ImageManager.shared.imageURL(for: path)
            attributeSet.thumbnailURL = url
        }
        
        // Keywords
        var keywords = [categoryName, subCategoryName, brandName]
        keywords.append(contentsOf: item.colors.compactMap { ClothingColor.from(identifier: $0)?.displayName })
        keywords.append(contentsOf: item.materials.compactMap { ClothingMaterial(rawValue: $0)?.displayName })
        keywords.append(contentsOf: item.season.compactMap { Season.from(identifier: $0)?.displayName })
        keywords.append(contentsOf: item.occasion)
        
        attributeSet.keywords = keywords.filter { !$0.isEmpty }
        
        let searchableItem = CSSearchableItem(
            uniqueIdentifier: "item_\(item.id.uuidString)",
            domainIdentifier: "com.clevercloset.clothing",
            attributeSet: attributeSet
        )
        
        do {
            try await CSSearchableIndex.default().indexSearchableItems([searchableItem])
            #if DEBUG
            print("Indexed item in Spotlight: \(searchableItem.uniqueIdentifier)")
            #endif
        } catch {
            print("Failed to index item: \(error)")
        }
    }
    
    func unindexItem(id: UUID) async {
        do {
            try await CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: ["item_\(id.uuidString)"])
        } catch {
            print("Failed to unindex item: \(error)")
        }
    }
    
    func indexAll(items: [ClothingItem]) async {
        for item in items {
            await indexItem(item)
        }
    }
}
