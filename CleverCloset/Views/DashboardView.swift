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
    @State private var isLoading = true
    @State private var showMilestoneCelebration = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                // 欢迎区域
                welcomeSection
                
                // 统计卡片
                statisticsCards
                
                // 图表区域
                chartsSection
                
                // 色彩占比分析 (Pie Chart)
                colorDistributionSection
                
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
        .onAppear {
            if allItems.count > 0 && isLoading {
                // 模拟加载感
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation {
                        isLoading = false
                    }
                    checkMilestones()
                }
            } else if allItems.isEmpty {
                isLoading = false
            }
        }
    }
    
    private func checkMilestones() {
        // 里程碑：每 10 件衣服庆祝一次
        let count = allItems.count
        if count > 0 && count % 10 == 0 {
            let lastCelebrated = UserDefaults.standard.integer(forKey: "LastCelebratedMilestone")
            if count > lastCelebrated {
                showMilestoneCelebration = true
                ThemeManager.shared.showToast("🎉 达成里程碑：衣橱已数字化 \(count) 件单品！", type: .success)
                UserDefaults.standard.set(count, forKey: "LastCelebratedMilestone")
            }
        }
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
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                if isLoading {
                    ForEach(0..<4, id: \.self) { _ in
                        SkeletonView()
                            .frame(height: 140)
                    }
                } else {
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
                        title: "衣橱总价值",
                        value: String(format: "¥%.0f", totalClosetValue),
                        icon: "banknote.fill",
                        gradient: AppColors.gradientWarm
                    )
                    
                    GradientStatCard(
                        title: "平均 CPV",
                        value: String(format: "¥%.1f", averageCPV),
                        icon: "chart.pie.fill",
                        gradient: AppColors.gradientCool
                    )
                }
            }
            .confettiOverlay(isPresented: $showMilestoneCelebration)

            
            HStack(spacing: 16) {
                GradientStatCard(
                    title: "闲置衣物",
                    value: "\(idleItemsCount)",
                    icon: "exclamationmark.triangle.fill",
                    gradient: LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                
                GradientStatCard(
                    title: "平均穿着",
                    value: String(format: "%.1f", averageWearCount),
                    icon: "chart.bar.fill",
                    gradient: LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            }
        }
    }
    
    // MARK: - 图表区域
    
    private var chartsSection: some View {
        VStack(spacing: 20) {
            // 穿着趋势 (增强版)
            WearTrendChart(data: wearTrendData)
                .frame(minHeight: 250)
            
            // 类别和季节分布
            HStack(spacing: 20) {
                CategoryDistributionChart(data: categoryData)
                SeasonDistributionChart(data: seasonData)
            }
        }
    }
    
    // MARK: - 色彩板分析
    
    // MARK: - 色彩占比分析
    
    private var colorDistributionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("衣橱色彩格调", icon: "paintpalette.fill")
            
            HStack(spacing: 30) {
                // 环形图
                Chart(colorDistribution, id: \.name) { data in
                    SectorMark(
                        angle: .value("占比", data.percentage),
                        innerRadius: .ratio(0.65),
                        angularInset: 2
                    )
                    .foregroundStyle(data.color)
                    .cornerRadius(4)
                }
                .frame(width: 150, height: 150)
                .chartLegend(.hidden)
                .overlay {
                    VStack(spacing: 2) {
                        Text("\(allItems.count)")
                            .font(AppFonts.title(24))
                        Text("件衣服")
                            .font(AppFonts.caption(10))
                            .foregroundColor(.secondary)
                    }
                }
                
                // 图例
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(colorDistribution.prefix(5), id: \.name) { data in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(data.color)
                                .frame(width: 10, height: 10)
                            
                            Text(data.name)
                                .font(AppFonts.body(13))
                            
                            Spacer()
                            
                            Text("\(Int(data.percentage * 100))%")
                                .font(AppFonts.mono(12))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if colorDistribution.count > 5 {
                        Text("等 \(colorDistribution.count) 种颜色...")
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                            .padding(.top, 4)
                    }
                }
            }
        }
        .padding(24)
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .hoverEffect()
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
    
    private var totalClosetValue: Double {
        allItems.reduce(0) { $0 + $1.price }
    }
    
    private var averageCPV: Double {
        guard totalWearCount > 0 else { return 0 }
        return Double(totalClosetValue) / Double(totalWearCount)
    }
    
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
    
    private var colorDistribution: [(name: String, color: Color, percentage: Double)] {
        let total = Double(max(allItems.count, 1))
        var counts: [String: Int] = [:]
        
        for item in allItems {
            for colorIdent in item.colors {
                counts[colorIdent, default: 0] += 1
            }
        }
        
        return counts.map { ident, count in
            let colorObj = ClothingColor.from(identifier: ident)
            return (
                name: colorObj?.rawValue ?? ident,
                color: ColorMapping.color(for: ident),
                percentage: Double(count) / total
            )
        }.sorted { $0.percentage > $1.percentage }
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
                
                HStack(spacing: 8) {
                    if let subCategory = item.subCategory {
                        Text(subCategory)
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                    }
                    
                    if let cpw = item.costPerWear {
                        Text("CPV ¥\(Int(cpw))")
                            .font(AppFonts.caption(10))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(cpw < 20 ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
                            .foregroundColor(cpw < 20 ? .green : .orange)
                            .cornerRadius(4)
                    }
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
