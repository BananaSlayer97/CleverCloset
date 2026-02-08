//
//  DashboardView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

struct DashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.wearCount, ascending: false)],
        animation: .default)
    private var allItems: FetchedResults<ClothingItem>
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 统计卡片
                statisticsCards
                
                // 排行榜
                HStack(alignment: .top, spacing: 20) {
                    // 穿得最多
                    mostWornSection
                    
                    // 最久没穿
                    leastWornSection
                }
            }
            .padding()
        }
        .navigationTitle("数据概览")
    }
    
    // MARK: - 统计卡片
    
    private var statisticsCards: some View {
        HStack(spacing: 16) {
            StatCard(
                title: "总衣服数",
                value: "\(allItems.count)",
                icon: "tshirt",
                color: .blue
            )
            
            StatCard(
                title: "总穿着次数",
                value: "\(totalWearCount)",
                icon: "figure.walk",
                color: .green
            )
            
            StatCard(
                title: "闲置衣物",
                value: "\(idleItemsCount)",
                icon: "exclamationmark.triangle",
                color: .orange
            )
            
            StatCard(
                title: "平均穿着",
                value: String(format: "%.1f次", averageWearCount),
                icon: "chart.bar",
                color: .purple
            )
        }
    }
    
    // MARK: - 穿得最多
    
    private var mostWornSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "crown.fill")
                    .foregroundColor(.yellow)
                Text("穿得最多")
                    .font(.headline)
            }
            
            VStack(spacing: 8) {
                ForEach(Array(mostWornItems.enumerated()), id: \.element) { index, item in
                    RankingRow(
                        rank: index + 1,
                        item: item,
                        valueText: "\(item.wearCount) 次"
                    )
                }
                
                if mostWornItems.isEmpty {
                    Text("暂无数据")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                }
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(12)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - 最久没穿
    
    private var leastWornSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "clock.badge.exclamationmark")
                    .foregroundColor(.red)
                Text("最久没穿")
                    .font(.headline)
            }
            
            VStack(spacing: 8) {
                ForEach(Array(leastWornItems.enumerated()), id: \.element) { index, item in
                    RankingRow(
                        rank: index + 1,
                        item: item,
                        valueText: item.daysSinceLastWorn.map { "\($0) 天" } ?? "从未穿过"
                    )
                }
                
                if leastWornItems.isEmpty {
                    Text("暂无数据")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                }
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(12)
        }
        .frame(maxWidth: .infinity)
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
}

// MARK: - 统计卡片

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
            }
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - 排行行

struct RankingRow: View {
    let rank: Int
    let item: ClothingItem
    let valueText: String
    
    var body: some View {
        HStack(spacing: 12) {
            // 排名
            Text("\(rank)")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(rankColor)
                .frame(width: 24)
            
            // 缩略图
            ClothingThumbnailView(item: item)
            
            // 信息
            VStack(alignment: .leading, spacing: 2) {
                Text(item.categoryEnum?.rawValue ?? "未分类")
                    .font(.subheadline)
                if let subCategory = item.subCategory {
                    Text(subCategory)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // 数值
            Text(valueText)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
    
    private var rankColor: Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .secondary
        }
    }
}

#Preview {
    DashboardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
