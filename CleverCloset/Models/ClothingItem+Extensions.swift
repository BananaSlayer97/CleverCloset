//
//  ClothingItem+Extensions.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import CoreData

extension ClothingItem {
    
    // MARK: - 便捷初始化
    
    /// 创建新的衣物项目
    static func create(in context: NSManagedObjectContext) -> ClothingItem {
        let item = ClothingItem(context: context)
        item.id = UUID()
        item.createdAt = Date()
        item.wearCount = 0
        return item
    }
    
    
    // MARK: - 数组字段访问
    
    /// 季节列表
    var season: [String] {
        get { (seasonData as? [String]) ?? [] }
        set { seasonData = newValue.isEmpty ? nil : newValue as NSArray }
    }
    
    /// 颜色列表
    var colors: [String] {
        get { (colorsData as? [String]) ?? [] }
        set { colorsData = newValue.isEmpty ? nil : newValue as NSArray }
    }
    
    /// 材质列表
    var materials: [String] {
        get { (materialsData as? [String]) ?? [] }
        set { materialsData = newValue.isEmpty ? nil : newValue as NSArray }
    }
    
    // MARK: - 类型安全的访问器
    
    /// 获取类别枚举
    var categoryEnum: ClothingCategory? {
        ClothingCategory.from(identifier: category ?? "")
    }
    
    /// 设置类别枚举
    func setCategory(_ cat: ClothingCategory) {
        category = cat.identifier
    }
    
    /// 获取季节枚举列表
    var seasonEnums: [Season] {
        season.compactMap { Season.from(identifier: $0) }
    }
    
    /// 设置季节枚举列表
    func setSeasons(_ seasons: [Season]) {
        season = seasons.map { $0.identifier }
    }
    
    // MARK: - 使用统计
    
    /// 记录一次穿着
    func recordWear() {
        wearCount += 1
        lastWornAt = Date()
    }
    
    /// 计算平均穿着频率(次/月)
    var averageWearFrequency: Double {
        guard let createdAt = createdAt else { return 0 }
        let monthsSinceCreation = Date().timeIntervalSince(createdAt) / (30 * 24 * 60 * 60)
        guard monthsSinceCreation > 0 else { return 0 }
        return Double(wearCount) / monthsSinceCreation
    }
    
    /// 距离上次穿着的天数
    var daysSinceLastWorn: Int? {
        guard let lastWornAt = lastWornAt else { return nil }
        let days = Calendar.current.dateComponents([.day], from: lastWornAt, to: Date()).day
        return days
    }
    
    /// 是否为闲置衣物(超过90天未穿)
    var isIdle: Bool {
        guard let days = daysSinceLastWorn else { return true }
        return days > 90
    }
    
    // MARK: - 价值分析
    
    /// 单次穿着成本
    var costPerWear: Double? {
        guard price > 0, wearCount > 0 else { return nil }
        return price / Double(wearCount)
    }
    
    /// 是否为高性价比衣物(单次穿着成本低于10元)
    var isGoodValue: Bool {
        guard let cpw = costPerWear else { return false }
        return cpw < 10.0
    }
    
    // MARK: - 显示文本
    
    /// 季节显示文本
    var seasonText: String {
        let seasons = season
        return seasons.isEmpty ? "未设置" : seasons.joined(separator: "、")
    }
    
    /// 颜色显示文本
    var colorsText: String {
        let colorList = colors
        return colorList.isEmpty ? "未设置" : colorList.joined(separator: "、")
    }
    
    /// 材质显示文本
    var materialsText: String {
        let materialList = materials
        return materialList.isEmpty ? "未设置" : materialList.joined(separator: "、")
    }
    
    /// 价格显示文本
    var priceText: String {
        guard price > 0 else { return "未设置" }
        return String(format: "¥%.2f", price)
    }
    
    /// 用于显示的名称 (计算属性)
    var name: String? {
        var components: [String] = []
        
        if let brand = brand, !brand.isEmpty {
            components.append(brand)
        }
        
        if let color = colors.first {
            // 尝试将颜色 ID 转为中文显示
            if let colorEnum = ClothingColor.from(identifier: color) {
                components.append(colorEnum.rawValue)
            } else {
                components.append(color)
            }
        }
        
        if let sub = subCategory, !sub.isEmpty {
            components.append(sub)
        } else if let cat = categoryEnum {
            components.append(cat.rawValue)
        }
        
        return components.isEmpty ? nil : components.joined(separator: " ")
    }
    
    // MARK: - 产品价值信息计算 ✨
    
    /// 拥有天数（从购买日期到今天）
    var daysOwned: Int {
        guard let purchaseDate = purchaseDate else { return 0 }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: purchaseDate, to: Date()).day ?? 0
        return max(0, days)
    }
    
    /// 平均每天成本（总价 / 拥有天数）
    var costPerDay: Double {
        guard price > 0, daysOwned > 0 else { return 0 }
        return price / Double(daysOwned)
    }
    
    
    /// 拥有天数显示文本
    var daysOwnedText: String {
        guard daysOwned > 0 else { return "未设置购买日期" }
        if daysOwned < 30 {
            return "\(daysOwned)天"
        } else if daysOwned < 365 {
            let months = daysOwned / 30
            return "\(months)个月"
        } else {
            let years = daysOwned / 365
            let months = (daysOwned % 365) / 30
            if months > 0 {
                return "\(years)年\(months)个月"
            } else {
                return "\(years)年"
            }
        }
    }
    
    /// 平均每天成本显示文本
    var costPerDayText: String {
        guard costPerDay > 0 else { return "¥0.00/天" }
        return String(format: "¥%.2f/天", costPerDay)
    }
    
    /// 每次穿着成本显示文本
    var costPerWearText: String {
        guard price > 0 else { return "未设置价格" }
        if wearCount == 0 {
            return "尚未穿着"
        }
        if let cpw = costPerWear {
            return String(format: "¥%.2f/次", cpw)
        }
        return "¥0.00/次"
    }
}

// MARK: - 查询辅助

extension ClothingItem {
    
    /// 按类别查询
    static func fetchRequest(category: ClothingCategory) -> NSFetchRequest<ClothingItem> {
        let request = NSFetchRequest<ClothingItem>(entityName: "ClothingItem")
        request.predicate = NSPredicate(format: "category == %@", category.identifier)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ClothingItem.createdAt, ascending: false)]
        return request
    }
    
    /// 查询闲置衣物
    static func fetchIdleItems() -> NSFetchRequest<ClothingItem> {
        let request = NSFetchRequest<ClothingItem>(entityName: "ClothingItem")
        let ninetyDaysAgo = Calendar.current.date(byAdding: .day, value: -90, to: Date())!
        request.predicate = NSPredicate(format: "lastWornAt < %@ OR lastWornAt == nil", ninetyDaysAgo as NSDate)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ClothingItem.lastWornAt, ascending: true)]
        return request
    }
    
    /// 查询高频穿着衣物
    static func fetchFrequentlyWornItems(minCount: Int = 10) -> NSFetchRequest<ClothingItem> {
        let request = NSFetchRequest<ClothingItem>(entityName: "ClothingItem")
        request.predicate = NSPredicate(format: "wearCount >= %d", minCount)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ClothingItem.wearCount, ascending: false)]
        return request
    }
}

// MARK: - 穿搭记录反向关系

extension ClothingItem {
    
    /// 获取包含此衣物的所有穿搭记录
    var outfitRecords: [OutfitRecord] {
        let set = outfits as? Set<OutfitRecord> ?? []
        return set.sorted { $0.date ?? Date() > ($1.date ?? Date()) }
    }
    
    /// 最近一次穿搭记录
    var lastOutfitRecord: OutfitRecord? {
        outfitRecords.first
    }
}
