//
//  SemanticSearchService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import CoreData

struct SemanticFilterResult {
    var searchText: String = ""
    var category: ClothingCategory?
    var seasons: [Season] = []
    var colors: [ClothingColor] = []
    var materials: [ClothingMaterial] = []
    var isIdle: Bool = false
    
    var hasFilters: Bool {
        category != nil || !seasons.isEmpty || !colors.isEmpty || !materials.isEmpty || isIdle
    }
}

class SemanticSearchService {
    static let shared = SemanticSearchService()
    
    private init() {}
    
    /// 解析自然语言查询并返回过滤结果
    func parseQuery(_ query: String) -> SemanticFilterResult {
        var result = SemanticFilterResult()
        let q = query.lowercased()
        
        // 1. 场景/特殊逻辑
        if q.contains("闲置") || q.contains("没穿") || q.contains("吃灰") {
            result.isIdle = true
        }
        
        // 2. 类别识别
        if q.contains("上衣") || q.contains("衣服") {
            result.category = .top
        } else if q.contains("裤") || q.contains("裙") {
            result.category = .bottom
        } else if q.contains("鞋") {
            result.category = .shoes
        } else if q.contains("外") || q.contains("夹克") {
            result.category = .outer
        }
        
        // 3. 季节识别
        if q.contains("春") { result.seasons.append(.spring) }
        if q.contains("夏") { result.seasons.append(.summer) }
        if q.contains("秋") { result.seasons.append(.autumn) }
        if q.contains("冬") { result.seasons.append(.winter) }
        
        // 4. 颜色识别 (中文映射)
        let colorMap: [String: ClothingColor] = [
            "黑": .black, "白": .white, "灰": .gray, "红": .red, 
            "蓝": .blue, "绿": .green, "黄": .yellow, "粉": .pink,
            "棕": .brown, "橙": .orange, "紫": .purple
        ]
        for (key, color) in colorMap {
            if q.contains(key) {
                result.colors.append(color)
            }
        }
        
        // 5. 材质识别
        if q.contains("棉") { result.materials.append(.cotton) }
        if q.contains("皮") { result.materials.append(.leather) }
        if q.contains("丝") { result.materials.append(.silk) }
        if q.contains("羊毛") || q.contains("毛") { result.materials.append(.wool) }
        
        // 6. 搜索文本 (降噪处理)
        // 简单处理：保留无法识别为特定元数据的词汇作为搜索文本
        // 这里简化：如果没有任何结果，则整个 query 作为搜索文本
        if !result.hasFilters {
            result.searchText = query
        }
        
        return result
    }
}
