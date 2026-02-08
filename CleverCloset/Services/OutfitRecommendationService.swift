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
            print("获取天气失败: \(error.localizedDescription)")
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
        let recentItemIDs = Set(recentRecords.flatMap { $0.itemIDs })
        
        // 生成推荐组合
        for _ in 0..<count {
            var outfitItems: [ClothingItem] = []
            var reasons: [String] = []
            var score: Double = 0
            
            // 选择上衣
            if let top = selectItem(from: suitableTops, avoiding: recentItemIDs) {
                outfitItems.append(top)
                if !recentItemIDs.contains(top.id?.uuidString ?? "") {
                    reasons.append("这件上衣最近没穿过")
                    score += 20
                }
            }
            
            // 选择下装
            if let bottom = selectItem(from: suitableBottoms, avoiding: recentItemIDs) {
                outfitItems.append(bottom)
                score += 15
            }
            
            // 冷天加外套
            if weather.temperature < 15, let outer = selectItem(from: suitableOuters, avoiding: recentItemIDs) {
                outfitItems.append(outer)
                reasons.append("天气较冷,推荐外套")
                score += 25
            }
            
            // 基于天气的理由
            reasons.append("适合\(Int(weather.temperature))°C \(weather.condition.rawValue)天气")
            score += 30
            
            if !outfitItems.isEmpty {
                recommendations.append(OutfitRecommendation(
                    items: outfitItems,
                    reason: reasons.joined(separator: "; "),
                    score: score
                ))
            }
        }
        
        return recommendations.sorted { $0.score > $1.score }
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
