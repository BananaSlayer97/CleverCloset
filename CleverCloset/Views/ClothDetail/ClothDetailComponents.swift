//
//  ClothDetailComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - 使用统计卡片
struct UsageStatisticsCard: View {
    @ObservedObject var item: ClothingItem
    var onRecordWear: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("使用统计", icon: "chart.bar")
            
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("穿着次数").foregroundColor(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(item.wearCount)").font(AppFonts.title(32)).foregroundStyle(AppColors.gradientPrimary)
                            Text("次").foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    Button(action: onRecordWear) {
                        Label("记录穿着", systemImage: "plus.circle.fill")
                            .font(AppFonts.headline()).foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .background(AppColors.gradientSecondary).cornerRadius(10)
                    }
                    .buttonStyle(.plain).floatingEffect()
                }
                
                Divider()
                
                VStack(spacing: 8) {
                    if let lastWornAt = item.lastWornAt {
                        InfoRow("最后穿着", value: lastWornAt.formatted(date: .abbreviated, time: .omitted))
                    }
                    if let days = item.daysSinceLastWorn {
                        InfoRow("距今天数", value: "\(days) 天", valueColor: days > 90 ? AppColors.danger : .secondary)
                    }
                    if let cpw = item.costPerWear {
                        InfoRow("单次成本", value: String(format: "¥%.2f", cpw), valueColor: item.isGoodValue ? AppColors.success : .secondary)
                    }
                    if item.daysOwned > 0 {
                        InfoRow("拥有时长", value: item.daysOwnedText)
                    }
                }
            }
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
    }
}

// MARK: - 服役记录时间轴
struct ServiceRecordSection: View {
    let records: [OutfitRecord]
    let currentItemId: UUID?
    var thumbnailAnimation: Namespace.ID
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("服役记录", icon: "clock.arrow.circlepath")
            
            if records.isEmpty {
                emptyRecordsView
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(records.prefix(10).enumerated()), id: \.offset) { index, record in
                        recordRow(record: record, isFirst: index == 0, isLast: index == records.prefix(10).count - 1)
                    }
                }
            }
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
    }
    
    private var emptyRecordsView: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: "calendar.badge.plus").font(.system(size: 32)).foregroundColor(.secondary.opacity(0.5))
                Text("尚无穿着记录").font(AppFonts.caption()).foregroundColor(.secondary)
            }
            .padding(.vertical, 20)
            Spacer()
        }
    }
    
    private func recordRow(record: OutfitRecord, isFirst: Bool, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 0) {
                Circle().fill(isFirst ? AppColors.primary : .secondary.opacity(0.5)).frame(width: 8, height: 8).padding(.top, 4)
                if !isLast { Rectangle().fill(Color.secondary.opacity(0.2)).frame(width: 2).frame(maxHeight: .infinity) }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(record.date?.formatted(date: .abbreviated, time: .omitted) ?? "未知日期").font(AppFonts.headline(14))
                if let note = record.note, !note.isEmpty { Text(note).font(AppFonts.caption()).foregroundColor(.secondary) }
                
                let others = (record.items?.allObjects as? [ClothingItem] ?? []).filter { $0.id != currentItemId }
                if !others.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(others) { other in
                                ClothingThumbnailView(item: other, animation: thumbnailAnimation).frame(width: 32, height: 32).cornerRadius(6)
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.bottom, 20)
        }
    }
}

// MARK: - 基本信息卡片
struct BasicInfoCard: View {
    @Binding var category: String
    @Binding var subCategory: String
    @Binding var brand: String
    var onSave: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("基本信息", icon: "info.circle")
            
            VStack(spacing: 12) {
                HStack {
                    Text("类别").foregroundColor(.secondary)
                    Spacer()
                    Picker("", selection: $category) {
                        ForEach(ClothingCategory.allCases, id: \.identifier) { cat in
                            Text(cat.rawValue).tag(cat.identifier)
                        }
                    }
                    .labelsHidden().frame(width: 150)
                }
                
                Divider()
                
                HStack {
                    Text("子类别").foregroundColor(.secondary)
                    Spacer()
                    TextField("如:T恤、衬衫", text: $subCategory)
                        .textFieldStyle(.roundedBorder).frame(width: 150)
                        .multilineTextAlignment(.trailing).onSubmit { onSave() }
                }
                
                Divider()
                
                HStack {
                    Text("品牌").foregroundColor(.secondary)
                    Spacer()
                    TextField("可选", text: $brand)
                        .textFieldStyle(.roundedBorder).frame(width: 150)
                        .multilineTextAlignment(.trailing).onSubmit { onSave() }
                }
            }
            .font(AppFonts.body())
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
    }
}

// MARK: - 购买信息卡片
struct PurchaseInfoCard: View {
    @Binding var purchaseDate: Date?
    @Binding var purchaseLocation: String
    @Binding var price: String
    var onSave: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("购买信息", icon: "cart")
            
            VStack(spacing: 12) {
                HStack {
                    Text("购买日期").foregroundColor(.secondary)
                    Spacer()
                    if let date = purchaseDate {
                        DatePicker("", selection: Binding(get: { date }, set: { purchaseDate = $0; onSave() }), displayedComponents: .date)
                            .labelsHidden()
                        Button(action: { purchaseDate = nil; onSave() }) {
                            Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                        }.buttonStyle(.plain)
                    } else {
                        Button("设置日期") { purchaseDate = Date(); onSave() }.buttonStyle(.bordered)
                    }
                }
                
                Divider()
                
                HStack {
                    Text("购买地点").foregroundColor(.secondary)
                    Spacer()
                    TextField("可选", text: $purchaseLocation)
                        .textFieldStyle(.roundedBorder).frame(width: 150)
                        .multilineTextAlignment(.trailing).onSubmit { onSave() }
                }
                
                Divider()
                
                HStack {
                    Text("价格").foregroundColor(.secondary)
                    Spacer()
                    HStack(spacing: 4) {
                        Text("¥").foregroundColor(.secondary)
                        TextField("0.00", text: $price)
                            .textFieldStyle(.roundedBorder).frame(width: 100)
                            .multilineTextAlignment(.trailing).onSubmit { onSave() }
                    }
                }
            }
            .font(AppFonts.body())
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
    }
}
