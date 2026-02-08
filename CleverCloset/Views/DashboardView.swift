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
    
    @State private var isLoading = true
    @State private var showMilestoneCelebration = false
    @State private var showStylePassport = false
    @State private var itemAppearStates: [Bool] = Array(repeating: false, count: 10)
    @State private var currentTips: [PredictiveTip] = []
    
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                // 欢迎区域
                welcomeSection
                
                // 智慧管家预测 (Phase 10)
                predictiveTipsSection
                
                // 统计卡片
                statisticsCards
                
                // 图表区域
                chartsSection
                
                // 风格基因分析 (Phase 10)
                styleDNASection
                
                // 风格进化与成就 (Phase 11)
                styleEvolutionSection
                achievementsSection
                
                // 色彩占比分析 (Pie Chart)
                colorDistributionSection
                
                // 排行榜
                HStack(alignment: .top, spacing: 20) {
                    mostWornSection
                    leastWornSection
                }
                
                // ✨ 产品价值分析 (新增)
                valueAnalysisSection
                
                // 数据与导出 (Phase 11)
                exportSection
            }
            .padding(24)
        }
        .background(AppColors.surfaceBackground.opacity(0.8))
        .navigationTitle("数据概览")
        .task {
            await updatePredictiveTips()
        }
        .onAppear {
            if isLoading {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation {
                        isLoading = false
                    }
                    checkMilestones()
                }
            }
        }
    }
    
    private func checkMilestones() {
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
                    .font(AppFonts.body(16))
                    .foregroundColor(.secondary)
            }
            .offset(y: isLoading ? 20 : 0)
            .opacity(isLoading ? 0 : 1)
            .animation(AppAnimations.liquid.delay(0.1), value: isLoading)
            
            Spacer()
            Text(Date(), style: .date)
                .font(AppFonts.caption(14))
                .foregroundColor(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .liquidGlassBackground(radius: 20)
        }
    }
    
    // MARK: - 智慧管家预测 (Phase 10)
    
    private var predictiveTipsSection: some View {
        Group {
            if !currentTips.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(AppColors.primary)
                        Text("智慧管家建议")
                            .font(AppFonts.headline(16))
                        Spacer()
                    }
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(currentTips.enumerated().map({$0}), id: \.element.id) { index, tip in
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(tip.severity == .warning ? Color.orange.opacity(0.2) : AppColors.primary.opacity(0.1))
                                            .frame(width: 32, height: 32)
                                            .pulseEffect(isActive: !isLoading)
                                        
                                        Image(systemName: tip.icon)
                                            .foregroundColor(tip.severity == .warning ? .orange : AppColors.primary)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(tip.title)
                                            .font(AppFonts.headline(14))
                                        Text(tip.subtitle)
                                            .font(AppFonts.caption(10))
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(12)
                                .frame(width: 280, alignment: .leading)
                                .liquidGlassBackground(radius: 16)
                                .offset(x: isLoading ? 40 : 0)
                                .opacity(isLoading ? 0 : 1)
                                .animation(AppAnimations.liquid.delay(Double(index) * 0.1 + 0.2), value: isLoading)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }
    
    private func tipColor(for severity: PredictiveTip.TipSeverity) -> Color {
        switch severity {
        case .warning: return .orange
        case .ritual: return .purple
        case .info: return AppColors.primary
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
                    .offset(y: isLoading ? 20 : 0)
                    .opacity(isLoading ? 0 : 1)
                    .animation(AppAnimations.liquid.delay(0.4), value: isLoading)
                    
                    GradientStatCard(
                        title: "衣橱总价值",
                        value: String(format: "¥%.0f", totalClosetValue),
                        icon: "banknote.fill",
                        gradient: AppColors.gradientWarm
                    )
                    .offset(y: isLoading ? 20 : 0)
                    .opacity(isLoading ? 0 : 1)
                    .animation(AppAnimations.liquid.delay(0.5), value: isLoading)
                    
                    GradientStatCard(
                        title: "平均 CPV",
                        value: String(format: "¥%.1f", averageCPV),
                        icon: "chart.pie.fill",
                        gradient: AppColors.gradientCool
                    )
                    .offset(y: isLoading ? 20 : 0)
                    .opacity(isLoading ? 0 : 1)
                    .animation(AppAnimations.liquid.delay(0.6), value: isLoading)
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
                .offset(y: isLoading ? 20 : 0)
                .opacity(isLoading ? 0 : 1)
                .animation(AppAnimations.liquid.delay(0.7), value: isLoading)
                
                GradientStatCard(
                    title: "平均穿着",
                    value: String(format: "%.1f", averageWearCount),
                    icon: "chart.bar.fill",
                    gradient: LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .offset(y: isLoading ? 20 : 0)
                .opacity(isLoading ? 0 : 1)
                .animation(AppAnimations.liquid.delay(0.8), value: isLoading)
            }
        }
    }
    
    // MARK: - 图表区域
    
    private var chartsSection: some View {
        VStack(spacing: 20) {
            WearTrendChart(data: wearTrendData)
                .frame(minHeight: 250)
                .offset(y: isLoading ? 30 : 0)
                .opacity(isLoading ? 0 : 1)
                .animation(AppAnimations.liquid.delay(0.7), value: isLoading)
            
            HStack(spacing: 20) {
                CategoryDistributionChart(data: categoryData)
                SeasonDistributionChart(data: seasonData)
            }
            .offset(y: isLoading ? 30 : 0)
            .opacity(isLoading ? 0 : 1)
            .animation(AppAnimations.liquid.delay(0.8), value: isLoading)
        }
    }
    
    // MARK: - 风格基因分析 (Phase 10)
    
    private var styleDNASection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                SectionHeader("个人风格基因 (Style DNA)", icon: "dna")
                Spacer()
                Button {
                    showStylePassport = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.text.rectangle")
                        Text("生成风格护照")
                    }
                    .font(AppFonts.caption(12))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppColors.primary.opacity(0.1))
                    .foregroundColor(AppColors.primary)
                    .cornerRadius(20)
                }
                .buttonStyle(.plain)
                .ccHoverEffect()
            }
            
            HStack(spacing: 40) {
                StyleRadarChart(data: styleDNAData)
                    .frame(width: 200, height: 200)
                    .padding(10)
                
                VStack(alignment: .leading, spacing: 16) {
                    Text(StyleDNAService.shared.generateStyleSummary(points: styleDNAData))
                        .font(AppFonts.body(14))
                        .foregroundColor(.primary)
                        .lineSpacing(4)
                        .padding(.bottom, 8)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(styleDNAData.sorted(by: { $0.value > $1.value }).prefix(3)) { point in
                            HStack(spacing: 8) {
                                Image(systemName: point.dimension.icon)
                                    .font(.caption)
                                    .foregroundColor(AppColors.primary)
                                
                                Text(point.dimension.rawValue)
                                    .font(AppFonts.caption())
                                
                                ProgressView(value: point.value, total: 100)
                                    .progressViewStyle(.linear)
                                    .tint(AppColors.gradientPrimary)
                                    .frame(width: 80)
                                
                                Text("\(Int(point.value))%")
                                    .font(AppFonts.mono(10))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        .padding(24)
        .liquidGlassBackground(radius: 24)
        .floatingEffect()
        .offset(y: isLoading ? 30 : 0)
        .opacity(isLoading ? 0 : 1)
        .animation(AppAnimations.liquid.delay(0.9), value: isLoading)
        .sheet(isPresented: $showStylePassport) {
            StylePassportView(
                dna: styleDNAData,
                topItems: mostWornItems,
                summary: StyleDNAService.shared.generateStyleSummary(points: styleDNAData)
            )
        }
    }
}
    
    // MARK: - 风格进化与成就 (Phase 11)
    
    private var styleEvolutionSection: some View {
        StyleEvolutionView(trendData: styleTrendData)
            .offset(y: isLoading ? 30 : 0)
            .opacity(isLoading ? 0 : 1)
            .animation(AppAnimations.liquid.delay(1.0), value: isLoading)
    }
    
    
    private var achievementsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("风格成就勋章", icon: "medal.fill")
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    ForEach(achievements) { achievement in
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(achievement.isUnlocked ? AppColors.gradientPrimary : LinearGradient(colors: [.gray.opacity(0.2)], startPoint: .top, endPoint: .bottom))
                                    .frame(width: 60, height: 60)
                                
                                Image(systemName: achievement.icon)
                                    .font(.title2)
                                    .foregroundColor(achievement.isUnlocked ? .white : .secondary)
                                
                                if !achievement.isUnlocked {
                                    Image(systemName: "lock.fill")
                                        .font(.caption2)
                                        .offset(x: 20, y: 20)
                                }
                            }
                            
                            Text(achievement.title)
                                .font(AppFonts.caption(12))
                                .foregroundColor(achievement.isUnlocked ? .primary : .secondary)
                        }
                        .frame(width: 80)
                        .opacity(achievement.isUnlocked ? 1.0 : 0.6)
                        .help(achievement.description)
                    }
                }
                .padding(.vertical, 10)
            }
        }
        .padding(24)
        .liquidGlassBackground(radius: 24)
        .floatingEffect()
        .offset(y: isLoading ? 30 : 0)
        .opacity(isLoading ? 0 : 1)
        .animation(AppAnimations.liquid.delay(1.1), value: isLoading)
    }
    
    // MARK: - 色彩占比分析
    
    private var colorDistributionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("衣橱色彩格调", icon: "paintpalette.fill")
            
            HStack(spacing: 30) {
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
        .liquidGlassBackground(radius: 24)
        .floatingEffect()
        .offset(y: isLoading ? 30 : 0)
        .opacity(isLoading ? 0 : 1)
        .animation(AppAnimations.liquid.delay(1.3), value: isLoading)
    }
    
    // MARK: - 数据与导出 (Phase 11)
    
    private var exportSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("数据资源与报表", icon: "doc.text.below.ecg.fill")
            
            HStack(spacing: 20) {
                Button(action: exportFullReport) {
                    HStack {
                        Image(systemName: "doc.append.fill")
                        VStack(alignment: .leading, spacing: 2) {
                            Text("导出年度衣橱报表")
                                .font(AppFonts.headline(14))
                            Text("包含所有单品的 CPV 分析与风格 DNA")
                                .font(AppFonts.caption(10))
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .liquidGlassBackground(radius: 16)
                }
                .buttonStyle(.plain)
                .ccHoverEffect()
                
                Button(action: { /* Future: iCloud Backup */ }) {
                    Image(systemName: "cloud.fill")
                        .font(.title3)
                        .padding(20)
                        .liquidGlassBackground(radius: 16)
                }
                .buttonStyle(.plain)
                .disabled(true)
            }
        }
    }
    
    private func exportFullReport() {
        let reportView = WardrobeReportView(
            items: Array(allItems),
            records: Array(allRecords),
            dna: styleDNAData
        )
        ExportService.shared.exportToPDF(view: reportView, fileName: "CleverCloset_AnnualReport_\(Date().formatted(.dateTime.year())).pdf")
    }
    
    // MARK: - 排行榜支持
    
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
                    Text("暂无数据").foregroundColor(.secondary).padding(.vertical, 24)
                }
            }
        }
    }
    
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
                    Text("暂无数据").foregroundColor(.secondary).padding(.vertical, 24)
                }
            }
        }
    }
    
    // MARK: - 产品价值分析 ✨
    
    private var valueAnalysisSection: some View {
        VStack(spacing: 20) {
            HStack(alignment: .top, spacing: 20) {
                // 最高性价比排行
                bestValueSection
                
                // 闲置衣物提醒
                idleItemsSection
            }
        }
    }
    
    /// 最高性价比排行（按每天成本从低到高）
    private var bestValueSection: some View {
        RankingCard(title: "最高性价比", icon: "star.fill", iconColor: .yellow) {
            VStack(spacing: 0) {
                ForEach(Array(bestValueItems.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(
                        rank: index + 1,
                        item: item,
                        valueText: item.costPerDayText,
                        isLast: index == bestValueItems.count - 1
                    )
                }
                if bestValueItems.isEmpty {
                    Text("暂无数据").foregroundColor(.secondary).padding(.vertical, 24)
                }
            }
        }
    }
    
    /// 闲置衣物提醒
    private var idleItemsSection: some View {
        RankingCard(title: "闲置衣物", icon: "exclamationmark.triangle.fill", iconColor: .orange) {
            VStack(spacing: 0) {
                ForEach(Array(idleItems.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(
                        rank: index + 1,
                        item: item,
                        valueText: "\(item.daysOwned)天未穿",
                        isLast: index == idleItems.count - 1
                    )
                }
                if idleItems.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(AppColors.success)
                        Text("所有衣物都在活跃使用中！")
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 24)
                }
            }
        }
    }
    
    // MARK: - 计算属性
    
    private var totalClosetValue: Double { allItems.reduce(0) { $0 + $1.price } }
    private var averageCPV: Double { totalWearCount > 0 ? totalClosetValue / Double(totalWearCount) : 0 }
    private var totalWearCount: Int { allItems.reduce(0) { $0 + Int($1.wearCount) } }
    private var averageWearCount: Double { allItems.isEmpty ? 0 : Double(totalWearCount) / Double(allItems.count) }
    private var idleItemsCount: Int { allItems.filter { $0.isIdle }.count }
    private var mostWornItems: [ClothingItem] { Array(allItems.filter { $0.wearCount > 0 }.prefix(5)) }
    
    private var leastWornItems: [ClothingItem] {
        let itemsWithLastWorn = allItems.filter { $0.lastWornAt != nil || $0.wearCount == 0 }
        let sorted = itemsWithLastWorn.sorted { item1, item2 in
            let days1 = item1.daysSinceLastWorn ?? 9999
            let days2 = item2.daysSinceLastWorn ?? 9999
            return days1 > days2
        }
        return Array(sorted.prefix(5))
    }
    
    // ✨ 最高性价比衣物（按每天成本从低到高，需要有购买日期和价格）
    private var bestValueItems: [ClothingItem] {
        let itemsWithValue = allItems.filter { $0.price > 0 && $0.daysOwned > 0 }
        let sorted = itemsWithValue.sorted { $0.costPerDay < $1.costPerDay }
        return Array(sorted.prefix(5))
    }
    
    // ✨ 闲置衣物（90天未穿或从未穿过）
    private var idleItems: [ClothingItem] {
        let ninetyDaysAgo = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        let idle = allItems.filter { item in
            if let lastWorn = item.lastWornAt {
                return lastWorn < ninetyDaysAgo
            } else {
                return item.wearCount == 0 && item.daysOwned > 7 // 至少拥有7天才算闲置
            }
        }
        let sorted = idle.sorted { $0.daysOwned > $1.daysOwned }
        return Array(sorted.prefix(5))
    }
    
    private var colorDistribution: [(name: String, color: Color, percentage: Double)] {
        let total = Double(max(allItems.count, 1))
        var counts: [String: Int] = [:]
        for item in allItems {
            for colorIdent in item.colors { counts[colorIdent, default: 0] += 1 }
        }
        return counts.map { ident, count in
            let colorObj = ClothingColor.from(identifier: ident)
            return (name: colorObj?.rawValue ?? ident, color: ColorMapping.color(for: ident), percentage: Double(count) / total)
        }.sorted { $0.percentage > $1.percentage }
    }
    
    private var wearTrendData: [WearTrendData] { ChartDataProvider.wearTrendData(from: Array(allRecords), days: 30) }
    private var categoryData: [CategoryData] { ChartDataProvider.categoryData(from: Array(allItems)) }
    private var seasonData: [SeasonData] { ChartDataProvider.seasonData(from: Array(allItems)) }
    private var styleDNAData: [StylePoint] { StyleDNAService.shared.analyzeStyleDNA(items: Array(allItems)) }
    
    private var styleTrendData: [StyleTrendPoint] {
        StyleDNAService.shared.analyzeStyleTrend(records: Array(allRecords), clothingItems: Array(allItems))
    }
    
    private var achievements: [StyleAchievement] {
        StyleDNAService.shared.calculateAchievements(items: Array(allItems), records: Array(allRecords))
    }
    private func updatePredictiveTips() async {
        let forecast = await OutfitRecommendationService.shared.getThreeDayForecast()
        let tips = OutfitRecommendationService.shared.generatePredictiveTips(items: Array(allItems), forecast: forecast)
        withAnimation {
            self.currentTips = tips
        }
    }
}

// MARK: - 风格雷达图组件

struct StyleRadarChart: View {
    let data: [StylePoint]
    
    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = min(geometry.size.width, geometry.size.height) / 2 * 0.8
            
            ZStack {
                ForEach(1...4, id: \.self) { i in
                    radarPolygonPath(center: center, radius: radius * CGFloat(i) / 4, sides: data.count)
                        .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
                }
                
                ForEach(0..<data.count, id: \.self) { i in
                    let angle = angleForIndex(i, total: data.count)
                    Path { path in
                        path.move(to: center)
                        path.addLine(to: pointOnCircle(center: center, radius: radius, angle: angle))
                    }
                    .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
                    
                    Text(data[i].dimension.rawValue)
                        .font(AppFonts.caption(10))
                        .foregroundColor(.secondary)
                        .position(pointOnCircle(center: center, radius: radius + 15, angle: angle))
                }
                
                radarPath(radius: radius, data: data, center: center)
                    .fill(AppColors.primary.opacity(0.2))
                
                radarPath(radius: radius, data: data, center: center)
                    .stroke(AppColors.primary, lineWidth: 2)
                
                ForEach(0..<data.count, id: \.self) { i in
                    let angle = angleForIndex(i, total: data.count)
                    let pointRadius = radius * CGFloat(data[i].value / 100)
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 6, height: 6)
                        .position(pointOnCircle(center: center, radius: pointRadius, angle: angle))
                }
            }
        }
    }
    
    private func angleForIndex(_ index: Int, total: Int) -> Double {
        return Double(index) * 2.0 * .pi / Double(total) - .pi / 2
    }
    
    private func pointOnCircle(center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        return CGPoint(
            x: center.x + radius * CGFloat(Foundation.cos(angle)),
            y: center.y + radius * CGFloat(Foundation.sin(angle))
        )
    }
    
    private func radarPolygonPath(center: CGPoint, radius: CGFloat, sides: Int) -> Path {
        var path = Path()
        for i in 0..<sides {
            let angle = angleForIndex(i, total: sides)
            let point = pointOnCircle(center: center, radius: radius, angle: angle)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
    
    private func radarPath(radius: CGFloat, data: [StylePoint], center: CGPoint) -> Path {
        var path = Path()
        for i in 0..<data.count {
            let angle = angleForIndex(i, total: data.count)
            let pointRadius = radius * CGFloat(data[i].value / 100)
            let point = pointOnCircle(center: center, radius: pointRadius, angle: angle)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - 增强排行榜行组件

struct EnhancedRankingRow: View {
    let rank: Int
    let item: ClothingItem
    let valueText: String
    let isLast: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // 排名徽章
            Text("\(rank)")
                .font(AppFonts.mono(14))
                .foregroundColor(rankColor)
                .frame(width: 28, height: 28)
                .background(rankColor.opacity(0.15))
                .clipShape(Circle())
            
            // 衣物信息
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name ?? item.subCategory ?? "未命名")
                    .font(AppFonts.body(13))
                    .lineLimit(1)
                
                Text(item.subCategory ?? "-")
                    .font(AppFonts.caption(11))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // 数值
            Text(valueText)
                .font(AppFonts.mono(12))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color.clear)
        .overlay(alignment: .bottom) {
            if !isLast {
                Divider()
                    .padding(.leading, 52)
            }
        }
    }
    
    private var rankColor: Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .blue
        }
    }
}
