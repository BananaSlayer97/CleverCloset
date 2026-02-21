import Foundation
import SwiftData

@Model
final class ClothingItem {
    var id: UUID = UUID()
    var imagePath: String?
    var cutoutImagePath: String?
    
    // Categorization
    var category: String?
    var subCategory: String?
    
    // Attributes
    var brand: String?
    var price: Double = 0.0
    var purchaseLocation: String?
    var purchaseDate: Date?
    var style: String?
    var fit: String?
    var pattern: String?
    
    // AI Metadata
    var aiDescription: String?
    
    // Statistics
    var wearCount: Int = 0
    var lastWornAt: Date?
    var createdAt: Date?
    
    // Array-based attributes (Requires mapping from raw Strings if CoreData used Transformable)
    var colorsData: [String]?
    var materialsData: [String]?
    var seasonData: [String]?
    var occasionData: [String]?
    
    // Relationships
    @Relationship(inverse: \OutfitRecord.items)
    var outfits: [OutfitRecord]?
    
    init(
        id: UUID = UUID(),
        imagePath: String? = nil,
        cutoutImagePath: String? = nil,
        category: String? = nil,
        subCategory: String? = nil,
        brand: String? = nil,
        price: Double = 0.0,
        purchaseLocation: String? = nil,
        purchaseDate: Date? = nil,
        style: String? = nil,
        fit: String? = nil,
        pattern: String? = nil,
        aiDescription: String? = nil,
        wearCount: Int = 0,
        lastWornAt: Date? = nil,
        createdAt: Date? = Date(),
        colorsData: [String]? = nil,
        materialsData: [String]? = nil,
        seasonData: [String]? = nil,
        occasionData: [String]? = nil,
        outfits: [OutfitRecord]? = nil
    ) {
        self.id = id
        self.imagePath = imagePath
        self.cutoutImagePath = cutoutImagePath
        self.category = category
        self.subCategory = subCategory
        self.brand = brand
        self.price = price
        self.purchaseLocation = purchaseLocation
        self.purchaseDate = purchaseDate
        self.style = style
        self.fit = fit
        self.pattern = pattern
        self.aiDescription = aiDescription
        self.wearCount = wearCount
        self.lastWornAt = lastWornAt
        self.createdAt = createdAt
        self.colorsData = colorsData
        self.materialsData = materialsData
        self.seasonData = seasonData
        self.occasionData = occasionData
        self.outfits = outfits
    }
}
