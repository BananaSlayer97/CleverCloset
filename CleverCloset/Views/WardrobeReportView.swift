//
//  WardrobeReportView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct WardrobeReportView: View {
    let items: [ClothingItem]
    let records: [OutfitRecord]
    let dna: [StylePoint]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("个人衣橱年度分析报表")
                        .font(.system(size: 28, weight: .bold))
                    Text("Wardrobe Intelligence & Analysis Report")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("日期: \(Date(), style: .date)")
                    Text("生成于 CleverCloset AI")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.bottom, 20)
            
            Divider()
            
            // Core Stats Section
            HStack(spacing: 40) {
                statBox(title: "总单品数", value: "\(items.count)")
                statBox(title: "累计价值", value: "¥\(Int(items.reduce(0) { $0 + $1.price }))")
                statBox(title: "平均 CPV", value: "¥\(String(format: "%.1f", averageCPV))")
                statBox(title: "记录天数", value: "\(records.count)")
            }
            
            // Style DNA Summary
            VStack(alignment: .leading, spacing: 15) {
                Text("风格基因分布 (Style DNA)")
                    .font(.headline)
                
                HStack(spacing: 50) {
                    StyleRadarChart(data: dna)
                        .frame(width: 150, height: 150)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(dna.sorted(by: { $0.value > $1.value })) { point in
                            HStack {
                                Text(point.dimension.rawValue)
                                    .frame(width: 60, alignment: .leading)
                                ProgressView(value: point.value, total: 100)
                                    .frame(width: 150)
                                Text("\(Int(point.value))%")
                                    .font(.system(.caption, design: .monospaced))
                            }
                        }
                    }
                }
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            .cornerRadius(15)
            
            // Top Value Items Table
            VStack(alignment: .leading, spacing: 15) {
                Text("高频穿着榜单 (Signature Items)")
                    .font(.headline)
                
                VStack(spacing: 0) {
                    tableHeader
                    ForEach(items.sorted(by: { $0.wearCount > $1.wearCount }).prefix(8)) { item in
                        tableRow(item: item)
                    }
                }
                .border(Color.gray.opacity(0.2))
            }
            
            Spacer()
            
            // Footer
            Text("© 2026 CleverCloset. 数字化你的穿搭灵感。")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(40)
        .frame(width: 600, height: 800) // A4 比例
        .background(Color.white)
    }
    
    private var averageCPV: Double {
        let totalValue = items.reduce(0) { $0 + $1.price }
        let totalWears = items.reduce(0) { $0 + Int($1.wearCount) }
        return totalWears > 0 ? totalValue / Double(totalWears) : 0
    }
    
    private func statBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3)
                .bold()
        }
    }
    
    private var tableHeader: some View {
        HStack {
            Text("名称").frame(width: 150, alignment: .leading)
            Text("类别").frame(width: 100, alignment: .leading)
            Text("次数").frame(width: 80, alignment: .leading)
            Text("单价").frame(width: 80, alignment: .leading)
            Text("CPV").frame(width: 80, alignment: .leading)
        }
        .font(.caption)
        .bold()
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.1))
    }
    
    private func tableRow(item: ClothingItem) -> some View {
        HStack {
            Text(item.name ?? "未命名").frame(width: 150, alignment: .leading)
                .lineLimit(1)
            Text(item.subCategory ?? "-").frame(width: 100, alignment: .leading)
            Text("\(item.wearCount)").frame(width: 80, alignment: .leading)
            Text("¥\(Int(item.price))").frame(width: 80, alignment: .leading)
            Text(String(format: "¥%.1f", item.costPerWear ?? 0)).frame(width: 80, alignment: .leading)
                .foregroundColor((item.costPerWear ?? 0) > 100 ? .red : .primary)
        }
        .font(.system(size: 11))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .dividerBorder()
    }
}

extension View {
    func dividerBorder() -> some View {
        self.overlay(VLine().stroke(Color.gray.opacity(0.1), lineWidth: 0.5), alignment: .bottom)
    }
}

struct VLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}
