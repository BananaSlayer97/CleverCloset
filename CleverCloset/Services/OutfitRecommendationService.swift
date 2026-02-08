//
//  OutfitRecommendationService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import CoreData

// MARK: - 天气数据

struct WeatherInfo {
    let temperature: Double      // 温度 (摄氏度)
    let condition: WeatherCondition
    let humidity: Double         // 湿度 (0-100)
    
    var recommendedSeason: [String] {
        switch temperature {
        case ..<10:
            return ["winter"]
        case 10..<18:
            return ["autumn", "spring"]
        case 18..<25:
            return ["spring", "autumn"]
        default:
            return ["summer"]
        }
    }
}

enum WeatherCondition: String {
    case sunny = "晴"
    case cloudy = "多云"
    case rainy = "雨"
    case snowy = "雪"
    case windy = "大风"
    
    var icon: String {
        switch self {
        case .sunny: return "sun.max.fill"
        case .cloudy: return "cloud.fill"
        case .rainy: return "cloud.rain.fill"
        case .snowy: return "cloud.snow.fill"
        case .windy: return "wind"
        }
    }
}

// MARK: - 推荐结果

struct OutfitRecommendation: Identifiable {
    let id = UUID()
    let items: [ClothingItem]
    let reason: String
    let score: Double
}

// MARK: - 推荐服务

class OutfitRecommendationService {
    static let shared = OutfitRecommendationService()
    
    private init() {}
    
    // MARK: - 获取天气
    
    func getCurrentWeather() async -> WeatherInfo {
        do {
            return try await WeatherService.shared.getCurrentWeather()
        } catch {
            #if DEBUG
            print("获取天气失败: \(error.localizedDescription)")
            #endif
            // 失败时返回模拟数据
            return simulateWeather()
        }
    }
    
    // MARK: - 模拟天气 (备用)
    
    private func simulateWeather() -> WeatherInfo {
        let month = Calendar.current.component(.month, from: Date())
        
        let temperature: Double
        let condition: WeatherCondition
        
        switch month {
        case 12, 1, 2:
            temperature = Double.random(in: -5...8)
            condition = Bool.random() ? .cloudy : .snowy
        case 3, 4, 5:
            temperature = Double.random(in: 12...22)
            condition = Bool.random() ? .sunny : .cloudy
        case 6, 7, 8:
            temperature = Double.random(in: 25...35)
            condition = Bool.random() ? .sunny : .rainy
        default:
            temperature = Double.random(in: 10...20)
            condition = .cloudy
        }
        
        return WeatherInfo(
            temperature: temperature,
            condition: condition,
            humidity: Double.random(in: 40...80)
        )
    }
    
    // MARK: - 生成推荐
    
    func generateRecommendations(
        weather: WeatherInfo,
        items: [ClothingItem],
        recentRecords: [OutfitRecord],
        count: Int = 3
    ) -> [OutfitRecommendation] {
        var recommendations: [OutfitRecommendation] = []
        
        // 按类别分组
        let tops = items.filter { $0.category == "top" }
        let bottoms = items.filter { $0.category == "bottom" }
        let outers = items.filter { $0.category == "outer" }
        
        // 过滤适合当前季节的衣物
        let suitableTops = filterBySeason(tops, seasons: weather.recommendedSeason)
        let suitableBottoms = filterBySeason(bottoms, seasons: weather.recommendedSeason)
        let suitableOuters = filterBySeason(outers, seasons: weather.recommendedSeason)
        
        // 获取最近穿过的衣物 ID
        let recentItemIDs = Set(recentRecords.flatMap { record in
            record.clothingItems.compactMap { $0.id?.uuidString }
        })
        
        // 生成推荐组合
        for _ in 0..<count {
            var outfitItems: [ClothingItem] = []
            var reasons: [String] = []
            var totalScore: Double = 0
            
            // 1. 选择上衣
            if let top = selectItemWithWeights(from: suitableTops, recentIDs: recentItemIDs) {
                outfitItems.append(top)
                let evaluation = evaluateItem(top, recentIDs: recentItemIDs, weather: weather)
                totalScore += evaluation.score
                if let reason = evaluation.reason { reasons.append(reason) }
            }
            
            // 2. 选择下装
            if let bottom = selectItemWithWeights(from: suitableBottoms, recentIDs: recentItemIDs) {
                outfitItems.append(bottom)
                let evaluation = evaluateItem(bottom, recentIDs: recentItemIDs, weather: weather)
                totalScore += evaluation.score
                if let reason = evaluation.reason { reasons.append(reason) }
            }
            
            // 3. 冷天加外套
            if weather.temperature < 15 {
                if let outer = selectItemWithWeights(from: suitableOuters, recentIDs: recentItemIDs) {
                    outfitItems.append(outer)
                    let evaluation = evaluateItem(outer, recentIDs: recentItemIDs, weather: weather)
                    totalScore += evaluation.score
                    if let reason = evaluation.reason { reasons.append(reason) }
                    reasons.append("天气较冷, 建议保暖")
                }
            }
            
            // 基于天气的理由
            reasons.insert("适合 \(Int(weather.temperature))°C \(weather.condition.rawValue)天气", at: 0)
            
            if !outfitItems.isEmpty {
                recommendations.append(OutfitRecommendation(
                    items: outfitItems,
                    reason: cleanReasons(reasons),
                    score: totalScore
                ))
            }
        }
        
        return recommendations.sorted { $0.score > $1.score }
    }
    
    // MARK: - 核心评估逻辑
    
    private func evaluateItem(_ item: ClothingItem, recentIDs: Set<String>, weather: WeatherInfo) -> (score: Double, reason: String?) {
        var score: Double = 0
        var reason: String? = nil
        
        // CPV 权重: 摊薄成本逻辑
        if let cpw = item.costPerWear, cpw > 50 {
            score += 30
            reason = "这件单品目前单次穿着成本较高 (¥\(Int(cpw))), 建议多穿几次摊薄成本"
        } else if item.wearCount == 0 && item.price > 0 {
            score += 40
            reason = "这件新买的单品还没穿过, 今天试试吧"
        }
        
        // 鲜活度: 最近没穿过加分
        if !recentIDs.contains(item.id?.uuidString ?? "") {
            score += 20
        }
        
        // 材质兼容性 (简单逻辑: 雨天避开真丝等)
        if weather.condition == .rainy && item.materials.contains("真丝") {
            score -= 50
            reason = "雨天不建议穿着易损材质"
        }
        
        return (score, reason)
    }
    
    private func selectItemWithWeights(from items: [ClothingItem], recentIDs: Set<String>) -> ClothingItem? {
        guard !items.isEmpty else { return nil }
        
        // 计算每个单品的权重
        let weightedItems = items.map { item -> (ClothingItem, Double) in
            var weight: Double = 1.0
            
            // 权重 1: CPV (高价低频单品权重翻倍)
            if let cpw = item.costPerWear, cpw > 50 {
                weight *= 2.0
            } else if item.wearCount == 0 {
                weight *= 2.5
            }
            
            // 权重 2: 最近是否穿过
            if recentIDs.contains(item.id?.uuidString ?? "") {
                weight *= 0.2
            }
            
            return (item, weight)
        }
        
        // 加权随机选择 (简单的轮盘赌算法)
        let totalWeight = weightedItems.reduce(0) { $0 + $1.1 }
        var randomValue = Double.random(in: 0...totalWeight)
        
        for (item, weight) in weightedItems {
            randomValue -= weight
            if randomValue <= 0 {
                return item
            }
        }
        
        return items.randomElement()
    }
    
    private func cleanReasons(_ reasons: [String]) -> String {
        // 去重并限制长度
        let uniqueReasons = Array(NSOrderedSet(array: reasons)) as? [String] ?? reasons
        return uniqueReasons.prefix(3).joined(separator: "; ")
    }
    
    // MARK: - 辅助方法
    
    private func filterBySeason(_ items: [ClothingItem], seasons: [String]) -> [ClothingItem] {
        items.filter { item in
            let itemSeasons = item.season
            if itemSeasons.isEmpty { return true } // 没有标记季节的视为四季通用
            return !Set(itemSeasons).isDisjoint(with: Set(seasons))
        }
    }
    
    private func selectItem(from items: [ClothingItem], avoiding recentIDs: Set<String>) -> ClothingItem? {
        // 优先选择最近没穿过的
        let notRecent = items.filter { !recentIDs.contains($0.id?.uuidString ?? "") }
        if !notRecent.isEmpty {
            return notRecent.randomElement()
        }
        return items.randomElement()
    }
}
