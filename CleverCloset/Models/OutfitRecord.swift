import Foundation
import SwiftData

@Model
final class OutfitRecord {
    var id: UUID = UUID()
    var date: Date?
    var note: String?
    
    // Relationships
    var items: [ClothingItem]?
    
    init(id: UUID = UUID(), date: Date? = Date(), note: String? = nil, items: [ClothingItem]? = nil) {
        self.id = id
        self.date = date
        self.note = note
        self.items = items
    }
}
