//
//  DashboardViewModel.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import CoreData
import Combine
import CoreLocation

@MainActor
class DashboardViewModel: ObservableObject {
    @Published var isLoading = true
    @Published var currentTips: [PredictiveTip] = []
    @Published var dailyRecommendation: OutfitRecommendation? = nil
    @Published var weatherError: String? = nil
    @Published var showMilestoneCelebration = false
    
    // Cached Analyzed Data
    @Published var styleDNA: [StylePoint] = []
    @Published var styleTrend: [StyleTrendPoint] = []
    @Published var achievements: [StyleAchievement] = []
    @Published var mostWornItems: [ClothingItem] = []
    @Published var leastWornItems: [ClothingItem] = []
    @Published var bestValueItems: [ClothingItem] = []
    @Published var idleItems: [ClothingItem] = []
    @Published var totalClosetValue: Double = 0
    @Published var totalWearCount: Int = 0
    @Published var averageCPW: Double = 0
    
    init() {
    }
    
    // MARK: - 业务逻辑
    
    func onAppear(allItemsCount: Int) {
        if isLoading {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation {
                    self.isLoading = false
                }
                self.checkMilestones(count: allItemsCount)
            }
        }
    }
    
    private func checkMilestones(count: Int) {
        if count > 0 && count % 10 == 0 {
            let lastCelebrated = UserDefaults.standard.integer(forKey: "LastCelebratedMilestone")
            if count > lastCelebrated {
                showMilestoneCelebration = true
                ThemeManager.shared.showToast("🎉 达成里程碑：衣橱已数字化 \(count) 件单品！", type: .success)
                UserDefaults.standard.set(count, forKey: "LastCelebratedMilestone")
            }
        }
    }
    
    func updateDashboardData(allItems: [ClothingItem], allRecords: [OutfitRecord]) async {
        let forecast: [WeatherInfo]
        var currentWeather: WeatherInfo? = nil
        do {
            let lat = LocationManager.shared.location?.coordinate.latitude
            let lon = LocationManager.shared.location?.coordinate.longitude
            currentWeather = try await WeatherService.shared.getCurrentWeather(latitude: lat, longitude: lon)
            forecast = currentWeather != nil ? [currentWeather!] : []
            weatherError = nil
        } catch {
            forecast = []
            weatherError = error.localizedDescription
            print("DashboardVM: 天气获取失败 - \(error.localizedDescription)")
        }
        
        let tips = OutfitRecommendationService.shared.generatePredictiveTips(items: allItems, forecast: forecast)
        
        // Premium Feature: Daily AI Recommendation
        let recommendations = await OutfitRecommendationService.shared.generateRecommendations(weather: currentWeather, items: allItems, recentRecords: allRecords, count: 1)
        
        // Async Data Analysis
        let dna = StyleDNAService.shared.analyzeStyleDNA(items: allItems)
        let trend = StyleDNAService.shared.analyzeStyleTrend(records: allRecords, clothingItems: allItems)
        let achs = StyleDNAService.shared.calculateAchievements(items: allItems, records: allRecords)
        
        let mostWorn = self.getMostWornItems(items: allItems)
        let leastWorn = self.getLeastWornItems(items: allItems)
        let bestValue = self.getBestValueItems(items: allItems)
        let idle = self.getIdleItems(items: allItems)
        
        let totalValue = self.calculateTotalClosetValue(items: allItems)
        let totalWears = self.calculateTotalWearCount(items: allItems)
        let avgCPW = totalWears > 0 ? totalValue / Double(totalWears) : 0
        
        withAnimation {
            self.currentTips = tips
            self.dailyRecommendation = recommendations.first
            
            self.styleDNA = dna
            self.styleTrend = trend
            self.achievements = achs
            
            self.mostWornItems = mostWorn
            self.leastWornItems = leastWorn
            self.bestValueItems = bestValue
            self.idleItems = idle
            
            self.totalClosetValue = totalValue
            self.totalWearCount = totalWears
            self.averageCPW = avgCPW
        }
    }
    
    // MARK: - 数据统计分析 (Helper Methods)
    
    func calculateTotalClosetValue(items: [ClothingItem]) -> Double {
        items.reduce(0) { $0 + $1.price }
    }
    
    func calculateTotalWearCount(items: [ClothingItem]) -> Int {
        items.reduce(0) { $0 + Int($1.wearCount) }
    }
    
    func calculateAverageCPW(items: [ClothingItem]) -> Double {
        let totalValue = calculateTotalClosetValue(items: items)
        let totalWears = calculateTotalWearCount(items: items)
        return totalWears > 0 ? totalValue / Double(totalWears) : 0
    }
    
    func getIdleItems(items: [ClothingItem]) -> [ClothingItem] {
        let ninetyDaysAgo = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        let idle = items.filter { item in
            if let lastWorn = item.lastWornAt {
                return lastWorn < ninetyDaysAgo
            } else {
                return item.wearCount == 0 && item.daysOwned > 7
            }
        }
        return Array(idle.sorted { $0.daysOwned > $1.daysOwned }.prefix(5))
    }
    
    func getColorDistribution(items: [ClothingItem]) -> [(name: String, color: Color, percentage: Double)] {
        let total = Double(max(items.count, 1))
        var counts: [String: Int] = [:]
        for item in items {
            for colorIdent in item.colors { counts[colorIdent, default: 0] += 1 }
        }
        return counts.map { ident, count in
            let colorObj = ClothingColor.from(identifier: ident)
            return (name: colorObj?.rawValue ?? ident, color: ColorMapping.color(for: ident), percentage: Double(count) / total)
        }.sorted { $0.percentage > $1.percentage }
    }
    
    func getMostWornItems(items: [ClothingItem]) -> [ClothingItem] {
        Array(items.filter { $0.wearCount > 0 }.prefix(5))
    }
    
    func getLeastWornItems(items: [ClothingItem]) -> [ClothingItem] {
        let itemsWithLastWorn = items.filter { $0.lastWornAt != nil || $0.wearCount == 0 }
        let sorted = itemsWithLastWorn.sorted { item1, item2 in
            let days1 = item1.daysSinceLastWorn ?? 9999
            let days2 = item2.daysSinceLastWorn ?? 9999
            return days1 > days2
        }
        return Array(sorted.prefix(5))
    }
    
    func getBestValueItems(items: [ClothingItem]) -> [ClothingItem] {
        let itemsWithValue = items.filter { $0.price > 0 && $0.wearCount > 0 }
        let sorted = itemsWithValue.sorted { ($0.costPerWear ?? Double.infinity) < ($1.costPerWear ?? Double.infinity) }
        return Array(sorted.prefix(5))
    }
}
