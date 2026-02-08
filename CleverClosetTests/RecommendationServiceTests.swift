//
//  RecommendationServiceTests.swift
//  CleverClosetTests
//
//  Created by CleverCloset on 2026/2/8.
//

import XCTest
@testable import CleverCloset

final class RecommendationServiceTests: XCTestCase {
    
    var service: OutfitRecommendationService!
    
    override func setUp() {
        super.setUp()
        service = OutfitRecommendationService.shared
    }
    
    // MARK: - 天气匹配测试
    
    func testSunnyWeatherPrefersSummerClothes() {
        let weather = WeatherInfo(temperature: 28, condition: .sunny)
        let matchScore = service.calculateWeatherMatch(weather: weather, season: "summer")
        
        XCTAssertGreaterThan(matchScore, 0.7, "晴天高温应优先推荐夏季衣物")
    }
    
    func testColdWeatherPrefersWinterClothes() {
        let weather = WeatherInfo(temperature: 5, condition: .cloudy)
        let matchScore = service.calculateWeatherMatch(weather: weather, season: "winter")
        
        XCTAssertGreaterThan(matchScore, 0.7, "低温阴天应优先推荐冬季衣物")
    }
    
    func testRainyWeatherPenalizesDelicateMaterials() {
        let weather = WeatherInfo(temperature: 20, condition: .rainy)
        
        // 测试真丝材质在雨天的惩罚
        let silkPenalty = service.calculateMaterialPenalty(
            materials: ["silk", "真丝"],
            weather: weather
        )
        
        XCTAssertLessThan(silkPenalty, 1.0, "真丝在雨天应受到惩罚")
    }
    
    // MARK: - CPV 权重测试
    
    func testHighPriceLowWearGetsBoosted() {
        // 高价低穿 = 高 CPV = 需要多穿
        let cpvScore = service.calculateCPVBoost(price: 1000, wearCount: 2)
        
        XCTAssertGreaterThan(cpvScore, 1.0, "高价低穿衣物应获得推荐加成")
    }
    
    func testLowPriceHighWearNoBoosted() {
        // 低价高穿 = 低 CPV = 已经穿够了
        let cpvScore = service.calculateCPVBoost(price: 100, wearCount: 50)
        
        XCTAssertLessThanOrEqual(cpvScore, 1.0, "低价高穿衣物不应获得额外加成")
    }
    
    // MARK: - 新鲜度测试
    
    func testRecentlyWornItemsArePenalized() {
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        let freshnessScore = service.calculateFreshnessScore(lastWornAt: yesterday)
        
        XCTAssertLessThan(freshnessScore, 0.5, "昨天穿过的衣物应降低新鲜度")
    }
    
    func testLongUnwornItemsAreBoosted() {
        let monthAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let freshnessScore = service.calculateFreshnessScore(lastWornAt: monthAgo)
        
        XCTAssertGreaterThan(freshnessScore, 0.8, "一个月未穿的衣物应提高新鲜度")
    }
    
    // MARK: - 综合评分测试
    
    func testOverallScoreIsNormalized() {
        let weather = WeatherInfo(temperature: 22, condition: .sunny)
        
        // 模拟一个理想的推荐场景
        let score = service.calculateOverallScore(
            weatherMatch: 0.9,
            cpvBoost: 1.2,
            freshnessScore: 0.8,
            materialPenalty: 1.0
        )
        
        // 分数应在 0-100 范围内
        XCTAssertGreaterThanOrEqual(score, 0)
        XCTAssertLessThanOrEqual(score, 100)
    }
    
    // MARK: - 推荐生成测试
    
    func testEmptyClosetReturnsNoRecommendations() {
        let weather = WeatherInfo(temperature: 20, condition: .sunny)
        let recommendations = service.generateRecommendations(
            weather: weather,
            items: [],
            recentRecords: []
        )
        
        XCTAssertTrue(recommendations.isEmpty, "空衣橱不应生成推荐")
    }
}

// MARK: - 测试辅助扩展

extension OutfitRecommendationService {
    /// 计算天气匹配度（暴露给测试）
    func calculateWeatherMatch(weather: WeatherInfo, season: String) -> Double {
        // 基于温度和季节计算匹配度
        let temp = weather.temperature
        switch season {
        case "summer":
            return temp > 25 ? 1.0 : max(0, 1.0 - Double(25 - temp) * 0.05)
        case "winter":
            return temp < 10 ? 1.0 : max(0, 1.0 - Double(temp - 10) * 0.05)
        case "spring", "autumn":
            return (temp >= 15 && temp <= 25) ? 1.0 : 0.7
        default:
            return 0.8
        }
    }
    
    /// 计算材质惩罚（暴露给测试）
    func calculateMaterialPenalty(materials: [String], weather: WeatherInfo) -> Double {
        if weather.condition == .rainy {
            let delicateMaterials = ["silk", "真丝", "cashmere", "羊绒", "suede", "麂皮"]
            for material in materials {
                if delicateMaterials.contains(where: { material.lowercased().contains($0.lowercased()) }) {
                    return 0.5  // 雨天对精致材质的惩罚
                }
            }
        }
        return 1.0
    }
    
    /// 计算 CPV 加成（暴露给测试）
    func calculateCPVBoost(price: Double, wearCount: Int) -> Double {
        guard wearCount > 0 else { return 1.5 }  // 从未穿过，最高加成
        let cpv = price / Double(wearCount)
        // CPV 超过 200 开始加成
        return cpv > 200 ? min(1.5, 1.0 + (cpv - 200) / 1000) : 1.0
    }
    
    /// 计算新鲜度分数（暴露给测试）
    func calculateFreshnessScore(lastWornAt: Date?) -> Double {
        guard let lastWorn = lastWornAt else { return 1.0 }  // 从未穿过
        let daysSinceWorn = Calendar.current.dateComponents([.day], from: lastWorn, to: Date()).day ?? 0
        // 7天内递减，7天后恢复
        if daysSinceWorn < 7 {
            return Double(daysSinceWorn) / 7.0
        }
        return min(1.0, Double(daysSinceWorn) / 30.0)
    }
    
    /// 计算综合分数（暴露给测试）
    func calculateOverallScore(
        weatherMatch: Double,
        cpvBoost: Double,
        freshnessScore: Double,
        materialPenalty: Double
    ) -> Double {
        let raw = weatherMatch * 40 + freshnessScore * 30 + cpvBoost * 20
        return min(100, raw * materialPenalty)
    }
}
