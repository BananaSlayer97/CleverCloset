//
//  OutfitScoringEngine.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import Foundation

class OutfitScoringEngine {
    /// 计算单件衣物的当前得分
    static func score(item: ClothingItem, weather: WeatherInfo?, recentIDs: Set<String>) -> (score: Double, reason: String?) {
        var score: Double = 50.0
        var reason: String? = nil
        
        // 1. 成本效益规则：优先推荐穿戴次数少的高价衣物
        if item.price > 0 && item.wearCount < 30 {
            score += 20
            reason = "建议分摊成本"
        }
        
        // 2. 新鲜度规则：降低近期穿过衣物的权重
        if let id = item.id?.uuidString, recentIDs.contains(id) {
            score -= 40
        }
        
        // 3. 天气适应性规则
        if let w = weather {
            // 雨天不穿真丝
            if w.condition == .rainy && item.materials.contains("真丝") {
                score -= 30
                reason = "雨天不宜穿着真丝"
            }
            
            // 温度规则 - 简易版
            // 假设 item 没有明确的适宜温度字段，这里仅作示例
            // 实际项目中应增加 warmthLevel 字段
        }
        
        return (score, reason)
    }
}
