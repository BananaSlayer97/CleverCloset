//
//  ClothingItem+Extensions.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation


extension ClothingItem {
    
    // MARK: - 便捷初始化
    // (create method moved to just using default init and modelContext.insert())
    
    
    // MARK: - 数组字段访问
    
    var season: [String] {
        get { seasonData ?? [] }
        set { seasonData = newValue.isEmpty ? nil : newValue }
    }
    
    var colors: [String] {
        get { colorsData ?? [] }
        set { colorsData = newValue.isEmpty ? nil : newValue }
    }
    
    var materials: [String] {
        get { materialsData ?? [] }
        set { materialsData = newValue.isEmpty ? nil : newValue }
    }
    
    var occasion: [String] {
        get { occasionData ?? [] }
        set { occasionData = newValue.isEmpty ? nil : newValue }
    }
    
    // MARK: - Enriched AI Metadata
    
    /// AI 风格
    var styleText: String? { style }
    
    /// AI 版型
    var fitText: String? { fit }
    
    /// AI 图案
    var patternText: String? { pattern }
    
    /// AI 详细描述
    var descriptionText: String? { aiDescription }
    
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
        let seasons = seasonEnums.map { $0.displayName }
        return seasons.isEmpty ? L10n.General.notSet : seasons.joined(separator: ", ")
    }
    
    /// 颜色显示文本
    var colorsText: String {
        let list = colors.compactMap { ClothingColor.from(identifier: $0)?.displayName }
        return list.isEmpty ? L10n.General.notSet : list.joined(separator: ", ")
    }
    
    /// 材质显示文本
    var materialsText: String {
        let list = materials.compactMap { ClothingMaterial.from(identifier: $0)?.displayName }
        return list.isEmpty ? L10n.General.notSet : list.joined(separator: ", ")
    }
    
    /// 价格显示文本
    var priceText: String {
        guard price > 0 else { return L10n.General.notSet }
        return AppFormatters.currency(max(0, price))
    }
    
    /// 用于显示的名称 (计算属性)
    var name: String? {
        var components: [String] = []
        
        if let brand = brand, !brand.isEmpty {
            components.append(brand)
        }
        
        if let colorId = colors.first, let color = ClothingColor.from(identifier: colorId) {
            components.append(color.displayName)
        }
        
        if let subId = subCategory, let sub = ClothingSubCategory.from(identifier: subId) {
            components.append(sub.displayName)
        } else if let sub = subCategory, !sub.isEmpty {
            components.append(sub) // Fallback for custom subcategories
        } else if let cat = categoryEnum {
            components.append(cat.displayName)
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
        guard daysOwned > 0 else { return L10n.ClothingItem.noPurchaseDate }
        if daysOwned < 30 {
            return L10n.ClothingItem.daysOwned(daysOwned)
        } else if daysOwned < 365 {
            let months = daysOwned / 30
            return L10n.ClothingItem.monthsOwned(months)
        } else {
            let years = daysOwned / 365
            let months = (daysOwned % 365) / 30
            if months > 0 {
                return "\(L10n.ClothingItem.yearsOwned(years)) \(L10n.ClothingItem.monthsOwned(months))"
            } else {
                return L10n.ClothingItem.yearsOwned(years)
            }
        }
    }
    
    /// 平均每天成本显示文本
    var costPerDayText: String {
        guard costPerDay > 0 else { return L10n.ClothingItem.costPerDay(AppFormatters.currency(0)) }
        return L10n.ClothingItem.costPerDay(AppFormatters.currency(costPerDay))
    }
    
    /// 每次穿着成本显示文本
    var costPerWearText: String {
        guard price > 0 else { return L10n.ClothingItem.notSet }
        if wearCount == 0 {
            return L10n.ClothingItem.notWornYet
        }
        if let cpw = costPerWear {
            return L10n.ClothingItem.costPerWear(AppFormatters.currency(cpw))
        }
        return L10n.ClothingItem.costPerWear(AppFormatters.currency(0))
    }
}

// MARK: - 查询辅助

extension ClothingItem {
    // Moved to inline SwiftData @Query and FetchDescriptor usage.
}

// MARK: - 穿搭记录反向关系

extension ClothingItem {
    
    /// 获取包含此衣物的所有穿搭记录
    var outfitRecords: [OutfitRecord] {
        let list = outfits ?? []
        return list.sorted { $0.date ?? Date() > ($1.date ?? Date()) }
    }
    
    /// 最近一次穿搭记录 (O(N) 时间复杂度)
    var lastOutfitRecord: OutfitRecord? {
        outfits?.max { ($0.date ?? Date.distantPast) < ($1.date ?? Date.distantPast) }
    }
}
