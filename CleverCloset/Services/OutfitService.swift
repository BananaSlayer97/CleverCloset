//
//  OutfitService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import CoreData

class OutfitService {
    static let shared = OutfitService()
    private init() {}
    
    // MARK: - Core Operations
    
    /// 创建新的穿搭记录
    func createRecord(date: Date, note: String?, items: [ClothingItem], in context: NSManagedObjectContext) throws {
        let record = OutfitRecord(context: context)
        record.id = UUID()
        record.date = date
        record.note = items.isEmpty ? note : (note?.isEmpty == true ? nil : note)
        
        // 设置关系
        items.forEach { record.addToItems($0) }
        
        // 更新单品统计
        updateWearStats(for: items, wornDate: date)
        
        try context.save()
    }
    
    /// 更新现有记录
    func updateRecord(_ record: OutfitRecord, date: Date, note: String?, items: [ClothingItem], in context: NSManagedObjectContext) throws {
        record.date = date
        record.note = note?.isEmpty == true ? nil : note
        
        // 更新关系：先清空旧的，再添加新的
        // 注意：这里为了简化逻辑，暂不处理"移除旧衣物减少 wearCount"的回滚逻辑，
        // 因为 wearCount 通常被视为累积值。若需精确回滚，需记录变更前的 items。
        // v1 版本我们只更新当前记录的关联。
        let oldItems = record.items as? Set<ClothingItem> ?? []
        record.removeFromItems(record.items ?? NSSet())
        items.forEach { record.addToItems($0) }
        
        // 可选：对新添加的衣物增加统计（如果不在旧集合中）
        let newItems = Set(items).subtracting(oldItems)
        updateWearStats(for: Array(newItems), wornDate: date)
        
        try context.save()
    }
    
    /// 删除记录
    func deleteRecord(_ record: OutfitRecord, in context: NSManagedObjectContext) throws {
        // 可选：减少关联衣物的 wearCount（视需求而定，目前暂不回滚）
        context.delete(record)
        try context.save()
    }
    
    // MARK: - Helpers
    
    private func updateWearStats(for items: [ClothingItem], wornDate: Date) {
        for item in items {
            item.wearCount += 1
            // 只有当新日期晚于当前记录日期时才更新
            if let last = item.lastWornAt, wornDate > last {
                item.lastWornAt = wornDate
            } else if item.lastWornAt == nil {
                item.lastWornAt = wornDate
            }
        }
    }
}
