//
//  ChartsView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import Charts
import CoreData

// MARK: - 穿着趋势图表

struct WearTrendChart: View {
    let data: [WearTrendData]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("穿着趋势", icon: "chart.line.uptrend.xyaxis")
            
            if data.isEmpty {
                Text("暂无数据")
                    .foregroundColor(.secondary)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else {
                Chart(data) { item in
                    LineMark(
                        x: .value("日期", item.date),
                        y: .value("次数", item.count)
                    )
                    .foregroundStyle(AppColors.gradientPrimary)
                    .interpolationMethod(.catmullRom)
                    
                    AreaMark(
                        x: .value("日期", item.date),
                        y: .value("次数", item.count)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppColors.primary.opacity(0.3), AppColors.primary.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
                    
                    PointMark(
                        x: .value("日期", item.date),
                        y: .value("次数", item.count)
                    )
                    .foregroundStyle(AppColors.primary)
                    .symbolSize(40)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 7)) { value in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month().day())
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .frame(height: 200)
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
}

// MARK: - 类别分布饼图

struct CategoryDistributionChart: View {
    let data: [CategoryData]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("类别分布", icon: "chart.pie")
            
            if data.isEmpty {
                Text("暂无数据")
                    .foregroundColor(.secondary)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else {
                HStack(spacing: 20) {
                    Chart(data) { item in
                        SectorMark(
                            angle: .value("数量", item.count),
                            innerRadius: .ratio(0.5),
                            angularInset: 2
                        )
                        .foregroundStyle(item.color)
                        .cornerRadius(4)
                    }
                    .frame(width: 160, height: 160)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(data) { item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(item.color)
                                    .frame(width: 10, height: 10)
                                Text(item.category)
                                    .font(AppFonts.caption())
                                Spacer()
                                Text("\(item.count)")
                                    .font(AppFonts.caption())
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
}

// MARK: - 季节分布图表

struct SeasonDistributionChart: View {
    let data: [SeasonData]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("季节分布", icon: "leaf")
            
            if data.isEmpty {
                Text("暂无数据")
                    .foregroundColor(.secondary)
                    .frame(height: 120)
                    .frame(maxWidth: .infinity)
            } else {
                Chart(data) { item in
                    BarMark(
                        x: .value("季节", item.season),
                        y: .value("数量", item.count)
                    )
                    .foregroundStyle(item.color)
                    .cornerRadius(8)
                }
                .frame(height: 120)
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
}

// MARK: - 数据模型

struct WearTrendData: Identifiable {
    let id = UUID()
    let date: Date
    let count: Int
}

struct CategoryData: Identifiable {
    let id = UUID()
    let category: String
    let count: Int
    let color: Color
}

struct SeasonData: Identifiable {
    let id = UUID()
    let season: String
    let count: Int
    let color: Color
}

// MARK: - 数据提供者

class ChartDataProvider {
    static func wearTrendData(from records: [OutfitRecord], days: Int = 30) -> [WearTrendData] {
        let calendar = Calendar.current
        let endDate = Date()
        let startDate = calendar.date(byAdding: .day, value: -days, to: endDate)!
        
        var result: [WearTrendData] = []
        var currentDate = startDate
        
        while currentDate <= endDate {
            let dayStart = calendar.startOfDay(for: currentDate)
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)!
            
            let count = records.filter { record in
                guard let date = record.date else { return false }
                return date >= dayStart && date < dayEnd
            }.count
            
            result.append(WearTrendData(date: currentDate, count: count))
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        
        return result
    }
    
    static func categoryData(from items: [ClothingItem]) -> [CategoryData] {
        let colors: [String: Color] = [
            "top": Color(hex: "667EEA"),
            "bottom": Color(hex: "2DCE89"),
            "outer": Color(hex: "FB6340"),
            "shoes": Color(hex: "11CDEF"),
            "accessory": Color(hex: "F5365C")
        ]
        
        let categoryNames: [String: String] = [
            "top": "上衣",
            "bottom": "裤子",
            "outer": "外套",
            "shoes": "鞋子",
            "accessory": "配饰"
        ]
        
        var counts: [String: Int] = [:]
        for item in items {
            let cat = item.category ?? "top"
            counts[cat, default: 0] += 1
        }
        
        return counts.map { key, value in
            CategoryData(
                category: categoryNames[key] ?? key,
                count: value,
                color: colors[key] ?? .gray
            )
        }.sorted { $0.count > $1.count }
    }
    
    static func seasonData(from items: [ClothingItem]) -> [SeasonData] {
        let colors: [String: Color] = [
            "spring": Color(hex: "38EF7D"),
            "summer": Color(hex: "FB6340"),
            "autumn": Color(hex: "FFB347"),
            "winter": Color(hex: "4FACFE")
        ]
        
        let seasonNames: [String: String] = [
            "spring": "春",
            "summer": "夏",
            "autumn": "秋",
            "winter": "冬"
        ]
        
        var counts: [String: Int] = [:]
        for item in items {
            for season in item.season {
                counts[season, default: 0] += 1
            }
        }
        
        let order = ["spring", "summer", "autumn", "winter"]
        return order.compactMap { key in
            guard let count = counts[key], count > 0 else { return nil }
            return SeasonData(
                season: seasonNames[key] ?? key,
                count: count,
                color: colors[key] ?? .gray
            )
        }
    }
}
