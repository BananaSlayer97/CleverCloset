//
//  StyleDNAService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

enum StyleDimension: String, CaseIterable, Identifiable {
    case minimalist = "极简"
    case professional = "商务"
    case casual = "休闲"
    case sporty = "运动"
    case elegant = "精致"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .minimalist: return L10n.Style.Dimension.minimalist
        case .professional: return L10n.Style.Dimension.professional
        case .casual: return L10n.Style.Dimension.casual
        case .sporty: return L10n.Style.Dimension.sporty
        case .elegant: return L10n.Style.Dimension.elegant
        }
    }
    
    var icon: String {
        switch self {
        case .minimalist: return "circle"
        case .professional: return "briefcase"
        case .casual: return "figure.walk"
        case .sporty: return "figure.run"
        case .elegant: return "star"
        }
    }
}

struct StylePoint: Identifiable {
    let id = UUID()
    let dimension: StyleDimension
    let value: Double
}

struct StyleTrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let dimension: StyleDimension
    let value: Double
}

struct StyleAchievement: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
    let isUnlocked: Bool
}

class StyleDNAService {
    static let shared = StyleDNAService()
    
    private init() {}
    
    /// 分析衣橱数据并产出风格 DNA
    func analyzeStyleDNA(items: [ClothingItem]) -> [StylePoint] {
        var scores: [StyleDimension: Double] = [
            .minimalist: 0,
            .professional: 0,
            .casual: 0,
            .sporty: 0,
            .elegant: 0
        ]
        
        guard !items.isEmpty else {
            return StyleDimension.allCases.map { StylePoint(dimension: $0, value: 0) }
        }
        
        for item in items {
            let weight = Double(1 + item.wearCount / 5) // 穿得越多的衣服，对风格的影响权重越大
            
            // 根据类别进行初步划分
            let category = item.categoryEnum ?? .top
            
            switch category {
            case .top:
                // Use identifiers for precise matching
                if item.subCategory == ClothingSubCategory.tShirt.identifier {
                    scores[.casual, default: 0] += 1 * weight
                    scores[.minimalist, default: 0] += 0.5 * weight
                } else if item.subCategory == ClothingSubCategory.shirt.identifier {
                    scores[.professional, default: 0] += 1 * weight
                    scores[.elegant, default: 0] += 0.5 * weight
                }
            case .bottom:
                if item.subCategory == ClothingSubCategory.jeans.identifier {
                    scores[.casual, default: 0] += 1 * weight
                } else if item.subCategory == ClothingSubCategory.trousers.identifier || item.subCategory == ClothingSubCategory.slacks.identifier {
                    scores[.professional, default: 0] += 1.2 * weight
                }
            case .outer:
                if item.subCategory == ClothingSubCategory.jacket.identifier {
                    scores[.professional, default: 0] += 1.5 * weight
                } else if item.subCategory == ClothingSubCategory.hoodie.identifier {
                    scores[.sporty, default: 0] += 1.2 * weight
                }
            case .shoes:
                if item.subCategory == ClothingSubCategory.sneakers.identifier {
                    scores[.sporty, default: 0] += 1.5 * weight
                } else if item.subCategory == ClothingSubCategory.loafers.identifier || item.subCategory == ClothingSubCategory.boots.identifier {
                    scores[.elegant, default: 0] += 1.5 * weight
                }
            default:
                scores[.minimalist, default: 0] += 0.5 * weight
            }
            
            // 根据颜色调整
            if item.colors.contains("black") || item.colors.contains("white") || item.colors.contains("gray") {
                scores[.minimalist, default: 0] += 0.3 * weight
            }
        }
        
        // 归一化处理 (0 to 100)
        let maxScore = scores.values.max() ?? 1.0
        return StyleDimension.allCases.map { dim in
            let normalizedValue = (scores[dim] ?? 0) / maxScore * 100
            return StylePoint(dimension: dim, value: normalizedValue)
        }
    }
    
    /// 生成 AI 风格摘要描述
    func generateStyleSummary(points: [StylePoint]) -> String {
        let topDimensions = points.sorted { $0.value > $1.value }.prefix(2)
        guard let first = topDimensions.first, first.value > 20 else {
            return L10n.Style.explorationDescription
        }
        
        let firstLabel = first.dimension.displayName
        if topDimensions.count > 1, let second = topDimensions.last, second.value > 15 {
            return L10n.Style.summaryMixed(firstLabel, second.dimension.displayName)
        } else {
            return L10n.Style.summarySingle(firstLabel)
        }
    }
    
    /// 分析历史风格趋势 (按月)
    func analyzeStyleTrend(records: [OutfitRecord], clothingItems: [ClothingItem]) -> [StyleTrendPoint] {
        var trendPoints: [StyleTrendPoint] = []
        let calendar = Calendar.current
        
        // 获取过去 6 个月的月份起始日期
        let now = Date()
        var months: [Date] = []
        for i in (0..<6).reversed() {
            if let date = calendar.date(byAdding: .month, value: -i, to: now),
               let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) {
                months.append(monthStart)
            }
        }
        
        for monthStart in months {
            // 找出在该月份及之前存在的衣服 (简化为所有衣服)
            // 过滤在该月份内有穿着记录的衣服，用以计算该月的“活跃风格”
            let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart)!
            
            let redundantRecords = records.filter { record in
                guard let date = record.date else { return false }
                return date >= monthStart && date < monthEnd
            }
            
            let activeItems = redundantRecords.flatMap { Array($0.clothingItems) }
            
            if activeItems.isEmpty {
                // 如果本月没穿衣服，则延续之前的衣橱构成分析 (较弱权重)
                let dna = analyzeStyleDNA(items: clothingItems)
                for point in dna {
                    trendPoints.append(StyleTrendPoint(date: monthStart, dimension: point.dimension, value: point.value * 0.8))
                }
            } else {
                let dna = analyzeStyleDNA(items: activeItems)
                for point in dna {
                    trendPoints.append(StyleTrendPoint(date: monthStart, dimension: point.dimension, value: point.value))
                }
            }
        }
        
        return trendPoints
    }
    
    /// 计算成就勋章
    func calculateAchievements(items: [ClothingItem], records: [OutfitRecord]) -> [StyleAchievement] {
        let dna = analyzeStyleDNA(items: items)
        let totalItems = items.count
        
        var achievements: [StyleAchievement] = []
        
        // 1. 风格大师系列
        for point in dna {
            if point.value > 80 {
                achievements.append(StyleAchievement(
                    title: L10n.Style.Achievement.masterTitle(point.dimension.displayName),
                    description: L10n.Style.Achievement.masterDesc,
                    icon: point.dimension.icon,
                    isUnlocked: true
                ))
            }
        }
        
        // 2. 数量系列
        achievements.append(StyleAchievement(
            title: L10n.Style.Achievement.tycoonTitle,
            description: L10n.Style.Achievement.tycoonDesc,
            icon: "banknote.fill",
            isUnlocked: totalItems >= 50
        ))
        
        // 3. 活跃度系列
        achievements.append(StyleAchievement(
            title: L10n.Style.Achievement.bloggerTitle,
            description: L10n.Style.Achievement.bloggerDesc,
            icon: "camera.fill",
            isUnlocked: records.count >= 30
        ))
        
        // 4. 性价比系列
        let highValueItems = items.filter { ($0.costPerWear ?? 999) < 20 && $0.wearCount > 10 }
        achievements.append(StyleAchievement(
            title: L10n.Style.Achievement.saverTitle,
            description: L10n.Style.Achievement.saverDesc,
            icon: "percent",
            isUnlocked: highValueItems.count >= 5
        ))
        
        return achievements
    }
}
