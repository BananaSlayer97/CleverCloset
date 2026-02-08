//
//  OutfitGenerator.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import Foundation

class OutfitGenerator {
    /// 基于评分生成推荐组合
    static func generate(
        tops: [ClothingItem],
        bottoms: [ClothingItem],
        outers: [ClothingItem],
        weather: WeatherInfo?,
        recentIDs: Set<String>,
        limit: Int = 3
    ) -> [OutfitRecommendation] {
        var results: [OutfitRecommendation] = []
        
        for _ in 0..<limit {
            var outfit: [ClothingItem] = []
            var reasons: [String] = []
            var totalScore: Double = 0
            
            // 选择上衣
            if let top = selectBestItem(from: tops, weather: weather, recentIDs: recentIDs) {
                outfit.append(top.item)
                totalScore += top.score
                if let r = top.reason { reasons.append(r) }
            }
            
            // 选择下装
            if let bottom = selectBestItem(from: bottoms, weather: weather, recentIDs: recentIDs) {
                outfit.append(bottom.item)
                totalScore += bottom.score
                if let r = bottom.reason { reasons.append(r) }
            }
            
            // 选择外套 (温度 < 18°C)
            if let w = weather, w.temperature < 18 {
                if let outer = selectBestItem(from: outers, weather: weather, recentIDs: recentIDs) {
                    outfit.append(outer.item)
                    totalScore += outer.score
                    if let r = outer.reason { reasons.append(r) }
                }
            }
            
            if !outfit.isEmpty {
                results.append(OutfitRecommendation(items: outfit, reason: cleanReasons(reasons), score: totalScore))
            }
        }
        
        // 排序：高分优先
        return results.sorted { $0.score > $1.score }
    }
    
    private static func selectBestItem(from items: [ClothingItem], weather: WeatherInfo?, recentIDs: Set<String>) -> (item: ClothingItem, score: Double, reason: String?)? {
        // 计算每个物品的得分
        let candidates = items.map { item -> (ClothingItem, Double, String?) in
            let result = OutfitScoringEngine.score(item: item, weather: weather, recentIDs: recentIDs)
            return (item, result.score, result.reason)
        }
        
        // 简单策略：选择得分最高的，或者 Top 3 随机
        // 这里简化为得分最高
        return candidates.max(by: { $0.1 < $1.1 })
    }
    
    private static func cleanReasons(_ reasons: [String]) -> String {
        let unique = Array(NSOrderedSet(array: reasons)) as? [String] ?? reasons
        return unique.prefix(2).joined(separator: "; ")
    }
}
