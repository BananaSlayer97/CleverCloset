//
//  Persistence.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftData
import SwiftUI

/// Preview persistence container for SwiftUI Previews
@MainActor
struct PersistenceController {
    static let shared = PersistenceController()
    
    static let previewContainer: ModelContainer = {
        let schema = Schema([ClothingItem.self, OutfitRecord.self])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        
        let categories: [(ClothingCategory, String)] = [
            (.top, ClothingSubCategory.tShirt.identifier),
            (.top, ClothingSubCategory.shirt.identifier),
            (.bottom, ClothingSubCategory.jeans.identifier),
            (.outer, ClothingSubCategory.jacket.identifier),
            (.shoes, ClothingSubCategory.sneakers.identifier)
        ]
        
        let seasons = [["summer"], ["spring", "autumn"], ["spring", "summer", "autumn"], ["spring", "autumn"], ["spring", "summer", "autumn", "winter"]]
        let colors = [["white"], ["blue"], ["blue"], ["black"], ["white", "black"]]
        let materials = [["cotton"], ["cotton"], ["denim"], ["polyester"], ["leather", "rubber"]]
        let brands = ["Uniqlo", "MUJI", "Levi's", "Nike", "Adidas"]
        let prices = [99.0, 299.0, 499.0, 599.0, 799.0]
        
        for i in 0..<5 {
            let item = ClothingItem()
            item.category = categories[i].0.identifier
            item.subCategory = categories[i].1
            item.season = seasons[i]
            item.colors = colors[i]
            item.materials = materials[i]
            item.brand = brands[i]
            item.purchaseDate = Calendar.current.date(byAdding: .month, value: -i * 2, to: Date())
            item.purchaseLocation = "线上购买"
            item.price = prices[i]
            item.wearCount = Int.random(in: 0...20)
            if item.wearCount > 0 {
                item.lastWornAt = Calendar.current.date(byAdding: .day, value: -Int.random(in: 1...30), to: Date())
            }
            context.insert(item)
        }
        
        return container
    }()
}

