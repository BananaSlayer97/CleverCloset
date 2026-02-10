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
            SectionHeader(L10n.Detail.usageStats, icon: "chart.bar")
            
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.Detail.wearCount).foregroundColor(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(item.wearCount)").font(AppFonts.title(32)).foregroundStyle(AppColors.gradientPrimary)
                            Text(L10n.General.times).foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    Button(action: onRecordWear) {
                        Label(L10n.Detail.recordWear, systemImage: "plus.circle.fill")
                            .font(AppFonts.headline()).foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .background(AppColors.gradientSecondary).cornerRadius(10)
                    }
                    .buttonStyle(.plain).floatingEffect()
                }
                
                Divider()
                
                VStack(spacing: 8) {
                    if let lastWornAt = item.lastWornAt {
                        InfoRow(L10n.Detail.lastWorn, value: lastWornAt.formatted(date: .abbreviated, time: .omitted))
                    }
                    if let days = item.daysSinceLastWorn {
                        InfoRow(L10n.Detail.daysSinceLastWorn, value: L10n.General.daysCount(days), valueColor: days > 90 ? AppColors.danger : .secondary)
                    }
                    if let cpw = item.costPerWear {
                        InfoRow(L10n.Detail.cpv, value: cpw.formattedCurrency, valueColor: item.isGoodValue ? AppColors.success : .secondary)
                    }
                    if item.daysOwned > 0 {
                        InfoRow(L10n.Detail.daysOwned, value: item.daysOwnedText)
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
            SectionHeader(L10n.Detail.serviceRecord, icon: "clock.arrow.circlepath")
            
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
                Text(L10n.Detail.noRecordsFound).font(AppFonts.caption()).foregroundColor(.secondary)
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
                Text(record.date?.formatted(date: .abbreviated, time: .omitted) ?? L10n.General.unknownDate).font(AppFonts.headline(14))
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
            SectionHeader(L10n.Detail.basicInfo, icon: "info.circle")
            
            VStack(spacing: 12) {
                HStack {
                    Text(L10n.AddClothing.category).foregroundColor(.secondary)
                    Spacer()
                    Picker("", selection: $category) {
                        ForEach(ClothingCategory.allCases, id: \.identifier) { cat in
                            Text(cat.displayName).tag(cat.identifier)
                        }
                    }
                    .labelsHidden().frame(width: 150)
                }
                
                Divider()
                
                HStack {
                    Text(L10n.AddClothing.subcategory).foregroundColor(.secondary)
                    Spacer()
                    TextField(L10n.AddClothing.subcategoryPlaceholder, text: $subCategory)
                        .textFieldStyle(.roundedBorder).frame(width: 150)
                        .multilineTextAlignment(.trailing).onSubmit { onSave() }
                }
                
                Divider()
                
                HStack {
                    Text(L10n.AddClothing.brand).foregroundColor(.secondary)
                    Spacer()
                    TextField(L10n.AddClothing.optional, text: $brand)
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
            SectionHeader(L10n.Detail.purchaseInfo, icon: "cart")
            
            VStack(spacing: 12) {
                HStack {
                    Text(L10n.AddClothing.purchaseDate).foregroundColor(.secondary)
                    Spacer()
                    if let date = purchaseDate {
                        DatePicker("", selection: Binding(get: { date }, set: { purchaseDate = $0; onSave() }), displayedComponents: .date)
                            .labelsHidden()
                        Button(action: { purchaseDate = nil; onSave() }) {
                            Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                        }.buttonStyle(.plain)
                    } else {
                        Button(L10n.AddClothing.setDate) { purchaseDate = Date(); onSave() }.buttonStyle(.bordered)
                    }
                }
                
                Divider()
                
                HStack {
                    Text(L10n.AddClothing.purchaseLocation).foregroundColor(.secondary)
                    Spacer()
                    TextField(L10n.AddClothing.optional, text: $purchaseLocation)
                        .textFieldStyle(.roundedBorder).frame(width: 150)
                        .multilineTextAlignment(.trailing).onSubmit { onSave() }
                }
                
                Divider()
                
                HStack {
                    Text(L10n.AddClothing.price).foregroundColor(.secondary)
                    Spacer()
                    HStack(spacing: 4) {
                        TextField("0.00", text: $price)
                            .textFieldStyle(.roundedBorder).frame(width: 120)
                            .multilineTextAlignment(.trailing).onSubmit { onSave() }
                    }
                }
            }
            .font(AppFonts.body())
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
    }
}
