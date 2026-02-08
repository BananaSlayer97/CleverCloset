//
//  DashboardView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import Charts

struct DashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.wearCount, ascending: false)],
        animation: .default)
    private var allItems: FetchedResults<ClothingItem>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)],
        animation: .default)
    private var allRecords: FetchedResults<OutfitRecord>
    
    @State private var selectedTab = 0
    
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                // 欢迎区域
                welcomeSection
                
                // 统计卡片
                statisticsCards
                
                // 图表区域
                chartsSection
                
                // 排行榜
                HStack(alignment: .top, spacing: 20) {
                    mostWornSection
                    leastWornSection
                }
            }
            .padding(24)
        }
        .background(AppColors.surfaceBackground)
        .navigationTitle("数据概览")
    }
    
    // MARK: - 欢迎区域
    
    private var welcomeSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(greetingText)
                    .font(AppFonts.title(28))
                Text("欢迎回到 CleverCloset")
                    .font(AppFonts.body())
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(Date(), style: .date)
                .font(AppFonts.caption(14))
                .foregroundColor(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .cornerRadius(20)
        }
    }
    
    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "早上好 ☀️"
        case 12..<18: return "下午好 🌤️"
        default: return "晚上好 🌙"
        }
    }
    
    // MARK: - 统计卡片
    
    private var statisticsCards: some View {
        HStack(spacing: 16) {
            GradientStatCard(
                title: "总衣服数",
                value: "\(allItems.count)",
                icon: "tshirt.fill",
                gradient: AppColors.gradientPrimary
            )
            
            GradientStatCard(
                title: "总穿着次数",
                value: "\(totalWearCount)",
                icon: "figure.walk",
                gradient: AppColors.gradientSecondary
            )
            
            GradientStatCard(
                title: "闲置衣物",
                value: "\(idleItemsCount)",
                icon: "exclamationmark.triangle.fill",
                gradient: AppColors.gradientWarm
            )
            
            GradientStatCard(
                title: "平均穿着",
                value: String(format: "%.1f", averageWearCount),
                icon: "chart.bar.fill",
                gradient: AppColors.gradientCool
            )
        }
    }
    
    // MARK: - 图表区域
    
    private var chartsSection: some View {
        VStack(spacing: 20) {
            // 穿着趋势
            WearTrendChart(data: wearTrendData)
            
            // 类别和季节分布
            HStack(spacing: 20) {
                CategoryDistributionChart(data: categoryData)
                SeasonDistributionChart(data: seasonData)
            }
        }
    }
    
    // MARK: - 穿得最多
    
    private var mostWornSection: some View {
        RankingCard(title: "穿得最多", icon: "crown.fill", iconColor: .yellow) {
            VStack(spacing: 0) {
                ForEach(Array(mostWornItems.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(
                        rank: index + 1,
                        item: item,
                        valueText: "\(item.wearCount) 次",
                        isLast: index == mostWornItems.count - 1
                    )
                }
                
                if mostWornItems.isEmpty {
                    Text("暂无数据")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 24)
                }
            }
        }
    }
    
    // MARK: - 最久没穿
    
    private var leastWornSection: some View {
        RankingCard(title: "最久没穿", icon: "clock.badge.exclamationmark.fill", iconColor: .red) {
            VStack(spacing: 0) {
                ForEach(Array(leastWornItems.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(
                        rank: index + 1,
                        item: item,
                        valueText: item.daysSinceLastWorn.map { "\($0) 天" } ?? "从未穿过",
                        isLast: index == leastWornItems.count - 1
                    )
                }
                
                if leastWornItems.isEmpty {
                    Text("暂无数据")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 24)
                }
            }
        }
    }
    
    // MARK: - 计算属性
    
    private var totalWearCount: Int {
        allItems.reduce(0) { $0 + Int($1.wearCount) }
    }
    
    private var averageWearCount: Double {
        guard !allItems.isEmpty else { return 0 }
        return Double(totalWearCount) / Double(allItems.count)
    }
    
    private var idleItemsCount: Int {
        allItems.filter { $0.isIdle }.count
    }
    
    private var mostWornItems: [ClothingItem] {
        Array(allItems.filter { $0.wearCount > 0 }.prefix(5))
    }
    
    private var leastWornItems: [ClothingItem] {
        let itemsWithLastWorn = allItems.filter { $0.lastWornAt != nil || $0.wearCount == 0 }
        let sorted = itemsWithLastWorn.sorted { item1, item2 in
            let days1 = item1.daysSinceLastWorn ?? 9999
            let days2 = item2.daysSinceLastWorn ?? 9999
            return days1 > days2
        }
        return Array(sorted.prefix(5))
    }
    
    // MARK: - 图表数据
    
    private var wearTrendData: [WearTrendData] {
        ChartDataProvider.wearTrendData(from: Array(allRecords), days: 30)
    }
    
    private var categoryData: [CategoryData] {
        ChartDataProvider.categoryData(from: Array(allItems))
    }
    
    private var seasonData: [SeasonData] {
        ChartDataProvider.seasonData(from: Array(allItems))
    }
}

// MARK: - 增强版排行行

struct EnhancedRankingRow: View {
    let rank: Int
    let item: ClothingItem
    let valueText: String
    let isLast: Bool
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            // 排名徽章
            ZStack {
                Circle()
                    .fill(rankGradient)
                    .frame(width: 28, height: 28)
                Text("\(rank)")
                    .font(AppFonts.caption(12))
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            // 缩略图
            ClothingThumbnailView(item: item)
            
            // 信息
            VStack(alignment: .leading, spacing: 2) {
                Text(item.categoryEnum?.rawValue ?? "未分类")
                    .font(AppFonts.body())
                if let subCategory = item.subCategory {
                    Text(subCategory)
                        .font(AppFonts.caption())
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // 数值
            Text(valueText)
                .font(AppFonts.headline(14))
                .foregroundColor(rank <= 3 ? rankColor : .secondary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(isHovered ? Color.primary.opacity(0.05) : Color.clear)
        .cornerRadius(8)
        .overlay(alignment: .bottom) {
            if !isLast {
                Divider()
                    .padding(.leading, 52)
            }
        }
        .onHover { hovering in
            withAnimation(AppAnimations.quick) {
                isHovered = hovering
            }
        }
    }
    
    private var rankColor: Color {
        switch rank {
        case 1: return Color(hex: "FFD700")
        case 2: return Color(hex: "C0C0C0")
        case 3: return Color(hex: "CD7F32")
        default: return .secondary
        }
    }
    
    private var rankGradient: LinearGradient {
        switch rank {
        case 1:
            return LinearGradient(colors: [Color(hex: "FFD700"), Color(hex: "FFA500")], startPoint: .top, endPoint: .bottom)
        case 2:
            return LinearGradient(colors: [Color(hex: "C0C0C0"), Color(hex: "A0A0A0")], startPoint: .top, endPoint: .bottom)
        case 3:
            return LinearGradient(colors: [Color(hex: "CD7F32"), Color(hex: "8B4513")], startPoint: .top, endPoint: .bottom)
        default:
            return LinearGradient(colors: [Color.secondary.opacity(0.5), Color.secondary.opacity(0.3)], startPoint: .top, endPoint: .bottom)
        }
    }
}

#Preview {
    DashboardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
