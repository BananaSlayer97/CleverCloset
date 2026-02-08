//
//  OutfitRecord+Extensions.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import CoreData

extension OutfitRecord {
    
    // MARK: - 便捷初始化
    
    /// 创建新的穿搭记录
    static func create(in context: NSManagedObjectContext) -> OutfitRecord {
        let record = OutfitRecord(context: context)
        record.id = UUID()
        record.date = Date()
        return record
    }
    
    // MARK: - 衣物访问
    
    /// 获取关联的 ClothingItem 列表 (按创建时间排序)
    var clothingItems: [ClothingItem] {
        let set = items as? Set<ClothingItem> ?? []
        return set.sorted { $0.createdAt ?? Date() > ($1.createdAt ?? Date()) }
    }
    
    /// 添加衣物
    func addClothingItem(_ item: ClothingItem) {
        addToItems(item)
    }
    
    /// 移除衣物
    func removeClothingItem(_ item: ClothingItem) {
        removeFromItems(item)
    }
    
    /// 检查是否包含某衣物
    func contains(_ item: ClothingItem) -> Bool {
        let set = items as? Set<ClothingItem> ?? []
        return set.contains(item)
    }
    
    // MARK: - 日期格式化
    
    /// 格式化日期显示
    var dateText: String {
        guard let date = date else { return "未知日期" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
    
    /// 星期几
    var weekdayText: String {
        guard let date = date else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
    
    // MARK: - 查询辅助
    
    /// 获取指定日期的穿搭记录
    static func fetchRecord(for date: Date, in context: NSManagedObjectContext) -> OutfitRecord? {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let request: NSFetchRequest<OutfitRecord> = OutfitRecord.fetchRequest()
        request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfDay as NSDate, endOfDay as NSDate)
        request.fetchLimit = 1
        
        return try? context.fetch(request).first
    }
    
    /// 获取某月所有穿搭记录
    static func fetchRecords(for month: Date, in context: NSManagedObjectContext) -> [OutfitRecord] {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: month)
        let startOfMonth = calendar.date(from: components)!
        let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth)!
        
        let request: NSFetchRequest<OutfitRecord> = OutfitRecord.fetchRequest()
        request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfMonth as NSDate, endOfMonth as NSDate)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)]
        
        return (try? context.fetch(request)) ?? []
    }
    
    /// 获取最近 N 条穿搭记录
    static func fetchRecentRecords(limit: Int = 30, in context: NSManagedObjectContext) -> [OutfitRecord] {
        let request: NSFetchRequest<OutfitRecord> = OutfitRecord.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)]
        request.fetchLimit = limit
        
        return (try? context.fetch(request)) ?? []
    }
}
