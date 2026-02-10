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
                
                VStack(spacing: 20) {
                    mostWornSection
                    leastWornSection
                }
                
                valueAnalysisSection
                
                exportSection
            }
            .padding(24)
        }
        .background(Color.clear) // Clear background to show mesh
        .navigationTitle(L10n.Dashboard.title)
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
                Text(L10n.Dashboard.welcome)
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
                Text(L10n.Dashboard.predictiveTips)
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
        GlassEffectContainer(spacing: 16) {
            HStack(spacing: 16) {
                if viewModel.isLoading {
                    ForEach(0..<2, id: \.self) { _ in
                        SkeletonView().frame(height: 140)
                    }
                } else {
                    GradientStatCard(
                        title: L10n.Dashboard.totalItems,
                        value: "\(allItems.count)",
                        icon: "tshirt.fill",
                        gradient: AppColors.gradientPrimary
                    )
                    
                    GradientStatCard(
                        title: L10n.Dashboard.totalWears,
                        value: "\(viewModel.calculateTotalWearCount(items: Array(allItems)))",
                        icon: "figure.walk",
                        gradient: AppColors.gradientSecondary
                    )
                }
            }
            
            HStack(spacing: 16) {
                GradientStatCard(
                    title: L10n.Dashboard.closetValue,
                    value: String(format: "¥%.0f", viewModel.calculateTotalClosetValue(items: Array(allItems))),
                    icon: "banknote.fill",
                    gradient: AppColors.gradientWarm
                )
                
                GradientStatCard(
                    title: L10n.Dashboard.avgCpv,
                    value: String(format: "¥%.1f", viewModel.calculateAverageCPW(items: Array(allItems))),
                    icon: "chart.pie.fill",
                    gradient: AppColors.gradientCool
                )
            }
        }
    }
    
    private var chartsSection: some View {
        GlassEffectContainer(spacing: 20) {
            WearTrendChart(data: ChartDataProvider.wearTrendData(from: Array(allRecords), days: 30))
                .frame(minHeight: 250)
            
            VStack(spacing: 20) {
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
        return GlassEffectContainer(spacing: 20) {
            HStack {
                SectionHeader(L10n.Dashboard.styleDNAFull, icon: "sparkles")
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
    }
    
    private var styleEvolutionSection: some View {
        StyleEvolutionView(trendData: StyleDNAService.shared.analyzeStyleTrend(records: Array(allRecords), clothingItems: Array(allItems)))
            .offset(y: viewModel.isLoading ? 30 : 0)
            .animation(AppAnimations.liquid.delay(1.0), value: viewModel.isLoading)
    }
    
    private var achievementsSection: some View {
        let achievements = StyleDNAService.shared.calculateAchievements(items: Array(allItems), records: Array(allRecords))
        return GlassEffectContainer(spacing: 16) {
            SectionHeader(L10n.Dashboard.styleAchievement, icon: "medal.fill")
            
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
    }
    
    private var colorDistributionSection: some View {
        let distribution = viewModel.getColorDistribution(items: Array(allItems))
        return GlassEffectContainer(spacing: 16) {
            SectionHeader(L10n.Dashboard.colorStyle, icon: "paintpalette.fill")
            HStack(spacing: 30) {
                // Simplified view using sub-components or local logic
                Text(L10n.Dashboard.colorAnalysis)
            }
        }
    }
    
    private var mostWornSection: some View {
        let items = viewModel.getMostWornItems(items: Array(allItems))
        return RankingCard(title: L10n.Dashboard.mostWorn, icon: "crown.fill", iconColor: .yellow) {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(rank: index + 1, item: item, valueText: "\(item.wearCount) 次", isLast: index == items.count - 1)
                }
            }
        }
    }
    
    private var leastWornSection: some View {
        let items = viewModel.getLeastWornItems(items: Array(allItems))
        return RankingCard(title: L10n.Dashboard.leastWorn, icon: "clock.badge.exclamationmark.fill", iconColor: .red) {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element) { index, item in
                    EnhancedRankingRow(rank: index + 1, item: item, valueText: item.daysSinceLastWorn.map { "\($0) 天" } ?? L10n.Detail.neverWorn, isLast: index == items.count - 1)
                }
            }
        }
    }
    
    private var valueAnalysisSection: some View {
        VStack(spacing: 20) {
            let bestValue = viewModel.getBestValueItems(items: Array(allItems))
            RankingCard(title: L10n.Dashboard.highCPV, icon: "star.fill", iconColor: .yellow) {
                VStack(spacing: 0) {
                    ForEach(Array(bestValue.enumerated()), id: \.element) { index, item in
                        EnhancedRankingRow(rank: index + 1, item: item, valueText: item.costPerWearText, isLast: index == bestValue.count - 1)
                    }
                }
            }
            
            let idle = viewModel.getIdleItems(items: Array(allItems))
            RankingCard(title: L10n.Dashboard.idleItems, icon: "exclamationmark.triangle.fill", iconColor: .orange) {
                VStack(spacing: 0) {
                    ForEach(Array(idle.enumerated()), id: \.element) { index, item in
                        EnhancedRankingRow(rank: index + 1, item: item, valueText: "\(item.daysOwned)天未穿", isLast: index == idle.count - 1)
                    }
                }
            }
        }
    }
    
    private var exportSection: some View {
        GlassEffectContainer(spacing: 16) {
            SectionHeader(L10n.Dashboard.dataReport, icon: "doc.text.below.ecg.fill")
            Button(action: exportFullReport) {
                HStack {
                    Image(systemName: "doc.append.fill")
                    Text(L10n.Dashboard.exportReport).font(AppFonts.headline(14))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppColors.primary.opacity(0.2))
                )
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
        case 5..<12: return L10n.Dashboard.greetingMorning
        case 12..<18: return L10n.Dashboard.greetingAfternoon
        default: return L10n.Dashboard.greetingEvening
        }
    }
}
