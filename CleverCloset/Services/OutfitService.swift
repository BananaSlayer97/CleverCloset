//
//  OutfitService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import Foundation
import SwiftData

class OutfitService {
    static let shared = OutfitService()
    private init() {}
    
    // MARK: - Core Operations
    
    /// 创建新的穿搭记录
    func createRecord(date: Date, note: String?, items: [ClothingItem], in context: ModelContext) throws {
        let record = OutfitRecord(date: date, note: items.isEmpty ? note : (note?.isEmpty == true ? nil : note), items: items)
        
        context.insert(record)
        
        // 更新单品统计
        updateWearStats(for: items, wornDate: date)
        
        // SwiftData autosaves, but we can manually save if needed immediately
        try context.save()
    }
    
    /// 更新现有记录
    func updateRecord(_ record: OutfitRecord, date: Date, note: String?, items: [ClothingItem], in context: ModelContext) throws {
        record.date = date
        record.note = note?.isEmpty == true ? nil : note
        
        // 更新关系：先清空旧的，再添加新的
        let oldItems = Set(record.items ?? [])
        record.items = items
        
        // 可选：对新添加的衣物增加统计（如果不在旧集合中）
        let newItems = Set(items).subtracting(oldItems)
        updateWearStats(for: Array(newItems), wornDate: date)
        
        try context.save()
    }
    
    /// 删除记录
    func deleteRecord(_ record: OutfitRecord, in context: ModelContext) throws {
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
