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
    @StateObject private var viewModel: DashboardViewModel
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.wearCount, ascending: false)],
        animation: .default)
    private var allItems: FetchedResults<ClothingItem>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)],
        animation: .default)
    private var allRecords: FetchedResults<OutfitRecord>
    
    init(context: NSManagedObjectContext) {
        _viewModel = StateObject(wrappedValue: DashboardViewModel(context: context))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                welcomeSection
                
                predictiveTipsSection
                
                statisticsCards
                
                chartsSection
                
                styleDNASection
                
                styleEvolutionSection
                
                achievementsSection
                
                colorDistributionSection
                
                HStack(alignment: .top, spacing: 20) {
                    mostWornSection
                    leastWornSection
                }
                
                valueAnalysisSection
                
                exportSection
            }
            .padding(24)
        }
        .background(AppColors.surfaceBackground.opacity(0.8))
        .navigationTitle("数据概览")
        .task {
            await viewModel.updatePredictiveTips(allItems: Array(allItems))
        }
        .onAppear {
            viewModel.onAppear(allItemsCount: allItems.count)
        }
        .sheet(isPresented: $viewModel.showMilestoneCelebration) {
            // Milestone Celebration handled by ViewModel
        }
    }
    
    // MARK: - 子视图组件 (逻辑已剥离至 ViewModel)
    
    private var welcomeSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(greetingText)
                    .font(AppFonts.title(28))
                Text("欢迎回到 CleverCloset")
                    .font(AppFonts.body(16))
                    .foregroundColor(.secondary)
            }
            .offset(y: viewModel.isLoading ? 20 : 0)
            .opacity(viewModel.isLoading ? 0 : 1)
            .animation(AppAnimations.liquid.delay(0.1), value: viewModel.isLoading)
            
            Spacer()
            Text(Date(), style: .date)
                .font(AppFonts.caption(14))
                .foregroundColor(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .liquidGlassBackground(radius: 20)
        }
    }
    
    private var predictiveTipsSection: some View {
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
                    if let error = viewModel.weatherError {
                        errorTipCard(error: error)
                    }
                    
                    ForEach(viewModel.currentTips.enumerated().map({$0}), id: \.element.id) { index, tip in
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(tip.severity == .warning ? Color.orange.opacity(0.2) : AppColors.primary.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                    .pulseEffect(isActive: !viewModel.isLoading)
                                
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
                        .offset(x: viewModel.isLoading ? 40 : 0)
                        .opacity(viewModel.isLoading ? 0 : 1)
                        .animation(AppAnimations.liquid.delay(Double(index) * 0.1 + 0.2), value: viewModel.isLoading)
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }
    
    private var statisticsCards: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                if viewModel.isLoading {
                    ForEach(0..<2, id: \.self) { _ in
                        SkeletonView().frame(height: 140)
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
                        value: "\(viewModel.calculateTotalWearCount(items: Array(allItems)))",
                        icon: "figure.walk",
                        gradient: AppColors.gradientSecondary
                    )
                }
            }
            
            HStack(spacing: 16) {
                GradientStatCard(
                    title: "衣橱总价值",
                    value: String(format: "¥%.0f", viewModel.calculateTotalClosetValue(items: Array(allItems))),
                    icon: "banknote.fill",
                    gradient: AppColors.gradientWarm
                )
                
                GradientStatCard(
                    title: "平均 CPW",
                    value: String(format: "¥%.1f", viewModel.calculateAverageCPW(items: Array(allItems))),
                    icon: "chart.pie.fill",
                    gradient: AppColors.gradientCool
                )
            }
        }
    }
    
    private var chartsSection: some View {
        VStack(spacing: 20) {
            WearTrendChart(data: ChartDataProvider.wearTrendData(from: Array(allRecords), days: 30))
                .frame(minHeight: 250)
            
            HStack(spacing: 20) {
                CategoryDistributionChart(data: ChartDataProvider.categoryData(from: Array(allItems)))
                SeasonDistributionChart(data: ChartDataProvider.seasonData(from: Array(allItems)))
            }
        }
        .offset(y: viewModel.isLoading ? 30 : 0)
        .opacity(viewModel.isLoading ? 0 : 1)
        .animation(AppAnimations.liquid.delay(0.7), value: viewModel.isLoading)
    }
    
    private var styleDNASection: some View {
        let dnaData = StyleDNAService.shared.analyzeStyleDNA(items: Array(allItems))
        return VStack(alignment: .leading, spacing: 20) {
            HStack {
                SectionHeader("个人风格基因 (Style DNA)", icon: "sparkles")
                Spacer()
            }
            
            HStack(spacing: 40) {
                StyleRadarChart(data: dnaData)
                    .frame(width: 200, height: 200)
                
                VStack(alignment: .leading, spacing: 16) {
                    Text(StyleDNAService.shared.generateStyleSummary(points: dnaData))
                        .font(AppFonts.body(14))
                        .lineSpacing(4)
                }
            }
        }
        .padding(24)
        .liquidGlassBackground(radius: 24)
    }
    
    private var styleEvolutionSection: some View {
        StyleEvolutionView(trendData: StyleDNAService.shared.analyzeStyleTrend(records: Array(allRecords), clothingItems: Array(allItems)))
            .offset(y: viewModel.isLoading ? 30 : 0)
            .animation(AppAnimations.liquid.delay(1.0), value: viewModel.isLoading)
    }
    
    private var achievementsSection: some View {
        let achievements = StyleDNAService.shared.calculateAchievements(items: Array(allItems), records: Array(allRecords))
        return VStack(alignment: .leading, spacing: 16) {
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
                                    .foregroundColor(achievement.isUnlocked ? .white : .secondary)
                            }
                            Text(achievement.title).font(AppFonts.caption(12))
                        }
                    }
                }
            }
        }
        .padding(24)
        .liquidGlassBackground(radius: 24)
    }
    
    private var colorDistributionSection: some View {
        let distribution = viewModel.getColorDistribution(items: Array(allItems))
        return VStack(alignment: .leading, spacing: 16) {
            SectionHeader("衣橱色彩格调", icon: "paintpalette.fill")
            HStack(spacing: 30) {
                // Simplified view using sub-components or local logic
                Text("色彩占比分析...")
            }
        }
        .padding(24)
        .liquidGlassBackground(radius: 24)
    }
    
    private var mostWornSection: some View {
        let items = viewModel.getMostWornItems(items: Array(allItems))
        return RankingCard(title: "穿得最多", icon: "crown.fill", iconColor: .yellow) {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(rank: index + 1, item: item, valueText: "\(item.wearCount) 次", isLast: index == items.count - 1)
                }
            }
        }
    }
    
    private var leastWornSection: some View {
        let items = viewModel.getLeastWornItems(items: Array(allItems))
        return RankingCard(title: "最久没穿", icon: "clock.badge.exclamationmark.fill", iconColor: .red) {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(rank: index + 1, item: item, valueText: item.daysSinceLastWorn.map { "\($0) 天" } ?? "从未穿过", isLast: index == items.count - 1)
                }
            }
        }
    }
    
    private var valueAnalysisSection: some View {
        HStack(spacing: 20) {
            let bestValue = viewModel.getBestValueItems(items: Array(allItems))
            RankingCard(title: "最高性价比", icon: "star.fill", iconColor: .yellow) {
                VStack(spacing: 0) {
                    ForEach(Array(bestValue.enumerated()), id: \.element) { index, item in
                        EnhancedRankingRow(rank: index + 1, item: item, valueText: item.costPerWearText, isLast: index == bestValue.count - 1)
                    }
                }
            }
            
            let idle = viewModel.getIdleItems(items: Array(allItems))
            RankingCard(title: "闲置衣物", icon: "exclamationmark.triangle.fill", iconColor: .orange) {
                VStack(spacing: 0) {
                    ForEach(Array(idle.enumerated()), id: \.element) { index, item in
                        EnhancedRankingRow(rank: index + 1, item: item, valueText: "\(item.daysOwned)天未穿", isLast: index == idle.count - 1)
                    }
                }
            }
        }
    }
    
    private var exportSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("数据资源与报表", icon: "doc.text.below.ecg.fill")
            Button(action: exportFullReport) {
                HStack {
                    Image(systemName: "doc.append.fill")
                    Text("导出年度衣橱报表").font(AppFonts.headline(14))
                }
                .padding(16)
                .liquidGlassBackground(radius: 16)
            }
            .buttonStyle(.plain)
        }
    }
    
    private func exportFullReport() {
        let reportView = WardrobeReportView(
            items: Array(allItems),
            records: Array(allRecords),
            dna: StyleDNAService.shared.analyzeStyleDNA(items: Array(allItems))
        )
        ExportService.shared.exportToPDF(view: reportView, fileName: "CleverCloset_AnnualReport.pdf")
    }
    
    private func errorTipCard(error: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.red)
            Text(error).font(AppFonts.caption(11)).foregroundColor(.secondary)
        }
        .padding(12)
        .liquidGlassBackground(radius: 12)
    }
    
    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "早上好 ☀️"
        case 12..<18: return "下午好 🌤️"
        default: return "晚上好 🌙"
        }
    }
}
