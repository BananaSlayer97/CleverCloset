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
    
    func generateRecommendations(weather: WeatherInfo?, items: [ClothingItem], recentRecords: [OutfitRecord], count: Int = 3) -> [OutfitRecommendation] {
        let tops = items.filter { $0.category == "top" }
        let bottoms = items.filter { $0.category == "bottom" }
        let outers = items.filter { $0.category == "outer" }
        
        // 收集近期已穿过的单品 ID
        let recentItemIDs = Set(recentRecords.flatMap { ($0.items?.allObjects as? [ClothingItem] ?? []).compactMap { $0.id?.uuidString } })
        
        // 调用生成器
        return OutfitGenerator.generate(
            tops: tops,
            bottoms: bottoms,
            outers: outers,
            weather: weather,
            recentIDs: recentItemIDs,
            limit: count
        )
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
