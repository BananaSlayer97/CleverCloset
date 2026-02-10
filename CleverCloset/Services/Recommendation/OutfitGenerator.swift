//
//  OutfitGenerator.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import Foundation

//
//  OutfitGenerator.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import Foundation

class OutfitGenerator {
    /// 基于评分生成推荐组合 (Async + DTO)
    static func generate(
        tops: [ScoringItem],
        bottoms: [ScoringItem],
        outers: [ScoringItem],
        weather: WeatherInfo?,
        recentIDs: Set<String>,
        limit: Int = 3
    ) async -> [OutfitRecommendation] {
        var results: [OutfitRecommendation] = []
        
        // 并发计算所有候选单品的得分
        // 注意：这里数据量通常不大 (几十到几百)，直接 map 计算即可
        // 如果数据量巨大，可以考虑 TaskGroup 分块
        
        let topCandidates = scoreCandidates(tops, weather: weather, recentIDs: recentIDs)
        let bottomCandidates = scoreCandidates(bottoms, weather: weather, recentIDs: recentIDs)
        let outerCandidates = scoreCandidates(outers, weather: weather, recentIDs: recentIDs)
        
        // 生成推荐
        for _ in 0..<limit {
            var outfit: [ClothingItem] = [] // 最终结果还是需要 ClothingItem? 不，这里只返回 DTO 组合或 ID，Service 层再映射回 Core Data 对象
            // 为了保持 generator 的纯粹性，我们这里返回一个中间结构，Service 层负责重组
            // 但为了兼容现有架构，我们假设 Service 会处理 ID 映射
            // 稍等，generators 应该返回带 ID 的结果
            
            // 这里我们修改返回值，返回 (ids: [String], reason: String, score: Double)
            // 但为了不破坏太多，我们暂定返回一个 DTO 版的 Recommendation
            
            // 实际上，Service 层传进来的已经是 DTO 了，Generator 不应该碰 Core Data
            // 所以 generator 返回的应该是 [ScoringItem] 的组合
            // 我们需要修改 OutfitRecommendation 的定义或者由 Service 层重新组装
            
            // 策略：Generator 返回 (items: [ScoringItem], score: Double, reason: String)
            // Service 层再转回 OutfitRecommendation
        }
        
        // 重新思考：OutfitRecommendation 依赖 ClothingItem (Core Data)
        // Generator 应该返回 helper struct
        
        return [] // 占位，下面的实现会替代这里
    }
    
    // 定义中间产物
    struct GeneratedOutfit {
        let items: [ScoringItem]
        let score: Double
        let reason: String
    }
    
    static func generateRaw(
        tops: [ScoringItem],
        bottoms: [ScoringItem],
        outers: [ScoringItem],
        weather: WeatherInfo?,
        recentIDs: Set<String>,
        limit: Int = 3,
        lockedItem: ScoringItem? = nil
    ) async -> [GeneratedOutfit] {
        var results: [GeneratedOutfit] = []
        
        let topCandidates = scoreCandidates(tops, weather: weather, recentIDs: recentIDs)
        let bottomCandidates = scoreCandidates(bottoms, weather: weather, recentIDs: recentIDs)
        let outerCandidates = scoreCandidates(outers, weather: weather, recentIDs: recentIDs)
        
        // 用于去重 (简单的 ID 组合 hash)
        var usedCombinations = Set<String>()
        
        // 尝试生成 limit * 2 个，然后去重取 Top N
        for _ in 0..<(limit * 3) {
            var currentItems: [ScoringItem] = []
            var totalScore: Double = 0
            var reasons: [String] = []
            
            // 1. 处理 Top
            if let locked = lockedItem, locked.category == "top" {
                currentItems.append(locked)
                // 锁定物品即使分低也得展示，所以我们假设它有基础分或计算其实际分
                // 这里简单起见，不重复计算分，但为了 totalScore 有意义，我们应该算一下
                // 但 lockedItem 可能不在 candidates 里（如果 filter 掉了），所以重新计算一下
                let score = OutfitScoringEngine.score(item: locked, weather: weather, recentIDs: recentIDs)
                totalScore += score.score
                if let r = score.reason { reasons.append(r) }
            } else if let top = weightedSelect(from: topCandidates) {
                currentItems.append(top.item)
                totalScore += top.score
                if let r = top.reason { reasons.append(r) }
            }
            
            // 2. 处理 Bottom
            if let locked = lockedItem, locked.category == "bottom" {
                currentItems.append(locked)
                let score = OutfitScoringEngine.score(item: locked, weather: weather, recentIDs: recentIDs)
                totalScore += score.score
                if let r = score.reason { reasons.append(r) }
            } else if let bottom = weightedSelect(from: bottomCandidates) {
                currentItems.append(bottom.item)
                totalScore += bottom.score
                if let r = bottom.reason { reasons.append(r) }
            }
            
            // 3. 处理 Outer
            if let locked = lockedItem, locked.category == "outer" {
                currentItems.append(locked)
                let score = OutfitScoringEngine.score(item: locked, weather: weather, recentIDs: recentIDs)
                totalScore += score.score
                if let r = score.reason { reasons.append(r) }
            } else if let w = weather, w.temperature < 18 {
                if let outer = weightedSelect(from: outerCandidates) {
                    currentItems.append(outer.item)
                    totalScore += outer.score
                    if let r = outer.reason { reasons.append(r) }
                }
            }
            
            guard !currentItems.isEmpty else { continue }
            
            // 去重检查
            let comboID = currentItems.map { $0.id }.sorted().joined(separator: "-")
            if !usedCombinations.contains(comboID) {
                usedCombinations.insert(comboID)
                results.append(GeneratedOutfit(items: currentItems, score: totalScore, reason: cleanReasons(reasons)))
            }
            
            if results.count >= limit { break }
        }
        
        return results.sorted { $0.score > $1.score }
    }
    
    // MARK: - Helper Logic
    
    private static func scoreCandidates(_ items: [ScoringItem], weather: WeatherInfo?, recentIDs: Set<String>) -> [(item: ScoringItem, score: Double, reason: String?)] {
        // 并发计算？其实 map 很快，这里还是同步 map
        // 如果想利用多核，可以用 TaskGroup，但对于几百个 item 开销可能大于收益
        return items.map { item in
            let result = OutfitScoringEngine.score(item: item, weather: weather, recentIDs: recentIDs)
            return (item, result.score, result.reason)
        }
        // 过滤掉分太低的?
        .filter { $0.score > 0 }
        .sorted { $0.score > $1.score } // 预排序
    }
    
    /// 加权随机选择 (Weighted Random Selection)
    /// 从候选列表中，倾向于选择高分的，但保留随机性
    private static func weightedSelect(from candidates: [(item: ScoringItem, score: Double, reason: String?)]) -> (item: ScoringItem, score: Double, reason: String?)? {
        // 只从 Top 5 中选，避免选到太差的
        let topK = Array(candidates.prefix(5))
        guard !topK.isEmpty else { return nil }
        
        // 计算总权重 (score 必须为正，防止负分)
        let totalWeight = topK.reduce(0) { $0 + max(0.1, $1.score) }
        guard totalWeight > 0 else { return topK.first }
        
        let randomValue = Double.random(in: 0..<totalWeight)
        var currentSum: Double = 0
        
        for candidate in topK {
            currentSum += max(0.1, candidate.score)
            if randomValue <= currentSum {
                return candidate
            }
        }
        
        return topK.first
    }
    
    private static func cleanReasons(_ reasons: [String]) -> String {
        let unique = Array(NSOrderedSet(array: reasons)) as? [String] ?? reasons
        return unique.prefix(2).joined(separator: "; ")
    }
}
