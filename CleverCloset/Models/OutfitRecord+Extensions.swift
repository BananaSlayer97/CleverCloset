//
//  OutfitRecord+Extensions.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import SwiftData

extension OutfitRecord {
    
    // MARK: - 便捷初始化
    // (moved to direct init and modelContext.insert())
    
    // MARK: - 衣物访问
    
    /// 获取关联的 ClothingItem 列表 (按创建时间排序)
    var clothingItems: [ClothingItem] {
        return (items ?? []).sorted { ($0.createdAt ?? Date()) > ($1.createdAt ?? Date()) }
    }
    
    /// 添加衣物
    func addClothingItem(_ item: ClothingItem) {
        if items == nil {
            items = []
        }
        if !(items!.contains(where: { $0.id == item.id })) {
            items!.append(item)
        }
    }
    
    /// 移除衣物
    func removeClothingItem(_ item: ClothingItem) {
        items?.removeAll(where: { $0.id == item.id })
    }
    
    /// 检查是否包含某衣物
    func contains(_ item: ClothingItem) -> Bool {
        return items?.contains(where: { $0.id == item.id }) ?? false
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
    // (Moved to SwiftData @Query and FetchDescriptor where used)
}
