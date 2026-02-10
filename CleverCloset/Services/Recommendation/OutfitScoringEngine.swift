//
//  OutfitScoringEngine.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import Foundation

class OutfitScoringEngine {
    /// 计算单件 DTO 的当前得分 (纯逻辑, 无 Core Data)
    static func score(item: ScoringItem, weather: WeatherInfo?, recentIDs: Set<String>) -> (score: Double, reason: String?) {
        var score: Double = 50.0 // 基础分
        var reason: String? = nil
        
        // 1. 成本效益规则 (The "Cost-per-wear" Boost)
        // 鼓励穿着那些很贵但没怎么穿过的衣服
        if item.price > 500 && item.wearCount < 5 {
            score += 25
            reason = "高价闲置唤醒"
        }
        
        // 2. 新鲜度规则 (The "Rotator")
        // 极力避免连续两天穿同一件，或者一周内穿太频繁
        if recentIDs.contains(item.id) {
            score -= 50
            return (score, "近期已穿过") // 直接返回低分
        }
        
        // 3. 天气适应性规则 (The "Weather Aware")
        if let w = weather {
            // -- 温度检查 --
            if w.temperature < 15 {
                // 冷天
                if item.isWarm {
                    score += 30
                    reason = "保暖材质推荐"
                } else if item.isCool {
                    score -= 20
                    reason = "材质过于单薄"
                }
            } else if w.temperature > 25 {
                // 热天
                if item.isCool {
                    score += 30
                    reason = "清凉透气"
                } else if item.isWarm {
                    score -= 40
                    reason = "材质过于厚重"
                }
            }
            
            // -- 降水检查 --
            if w.condition == .rainy || w.condition == .snowy {
                if item.materials.contains(where: { $0.contains("真丝") || $0.contains("翻毛皮") }) {
                    score -= 100 // 绝对禁止
                    reason = "雨雪天避免娇贵材质"
                }
                
                if item.isWaterproof {
                    score += 40
                    reason = "防水材质推荐" // 这里可以是 "Water-resistant gear"
                }
            }
        }
        
        // 4. 基础色彩规则 (可选扩展)
        // e.g. 如果是 "亮色" 且天气是 "Sunny"，加分
        
        return (score, reason)
    }
}
