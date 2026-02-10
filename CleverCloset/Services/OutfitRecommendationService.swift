//
//  OutfitRecommendationService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import CoreData

// MARK: - 模型定义



struct OutfitRecommendation: Identifiable {
    let id = UUID()
    let items: [ClothingItem]
    let reason: String
    let score: Double
}

struct PredictiveTip: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let icon: String
    let severity: TipSeverity
    enum TipSeverity { case info, warning, ritual }
}

// MARK: - 推荐服务

class OutfitRecommendationService {
    static let shared = OutfitRecommendationService()
    private init() {}
    
    func getCurrentWeather() async throws -> WeatherInfo {
        return try await WeatherService.shared.getCurrentWeather()
    }
    
    // MARK: - 推荐生成 (Coordinator)
    
    // MARK: - 推荐生成 (Coordinator)
    
    func generateRecommendations(
        weather: WeatherInfo?,
        items: [ClothingItem],
        recentRecords: [OutfitRecord],
        count: Int = 3,
        lockedItem: ClothingItem? = nil
    ) async -> [OutfitRecommendation] {
        // 1. (Main Thread) 快速映射 Core Data -> DTO
        // 并在 map 中建立 id -> object 的索引以便后续还原
        var itemMap: [String: ClothingItem] = [:]
        
        let allScoringItems = items.compactMap { item -> ScoringItem? in
            guard let id = item.id?.uuidString else { return nil }
            itemMap[id] = item
            
            // 提取材质列表
            let materials = item.materials
            
            return ScoringItem(
                id: id,
                category: item.category ?? "unknown",
                subCategory: item.subCategory ?? "",
                materials: materials,
                price: item.price,
                wearCount: Int(item.wearCount),
                lastWornDate: item.lastWornAt,
                color: item.colors.first
            )
        }
        
        let tops = allScoringItems.filter { $0.category == "top" }
        let bottoms = allScoringItems.filter { $0.category == "bottom" }
        let outers = allScoringItems.filter { $0.category == "outer" }
        
        // 2. 收集近期已穿过的单品 ID
        let recentItemIDs = Set(recentRecords.flatMap { ($0.items?.allObjects as? [ClothingItem] ?? []).compactMap { $0.id?.uuidString } })
        
        // 准备 lockedItem DTO
        var lockedScoringItem: ScoringItem? = nil
        if let locked = lockedItem, let id = locked.id?.uuidString {
            // 从 allScoringItems 中找，或者新建（如果是刚刚添加尚未在列表中的情况，虽然 items 应该包含它）
            lockedScoringItem = allScoringItems.first { $0.id == id }
        }
        
        // 3. (Background) 调用异步生成器
        let generated = await OutfitGenerator.generateRaw(
            tops: tops,
            bottoms: bottoms,
            outers: outers,
            weather: weather,
            recentIDs: recentItemIDs,
            limit: count,
            lockedItem: lockedScoringItem
        )
        
        // 4. (Main Thread) 还原为 OutfitRecommendation 对象
        return generated.compactMap { generatedOutfit in
            let clothingItems = generatedOutfit.items.compactMap { itemMap[$0.id] }
            guard !clothingItems.isEmpty else { return nil }
            
            return OutfitRecommendation(
                items: clothingItems,
                reason: generatedOutfit.reason,
                score: generatedOutfit.score
            )
        }
    }
    
    func generatePredictiveTips(items: [ClothingItem], forecast: [WeatherInfo]) -> [PredictiveTip] {
        var tips: [PredictiveTip] = []
        let idleCount = items.filter { $0.isIdle }.count // 假设 isIdle 扩展已存在
        if idleCount > 5 {
            tips.append(PredictiveTip(title: "闲置提醒", subtitle: "你有 \(idleCount) 件衣物已超过 90 天未穿着", icon: "pills", severity: .warning))
        }
        return tips
    }
}
