//
//  ClothDetailView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

struct ClothDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var item: ClothingItem
    
    @State private var showImageViewer = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 图片区域
                imageSection
                
                // 基本信息卡片
                basicInfoCard
                
                // 季节和颜色
                seasonColorCard
                
                // 材质
                materialCard
                
                // 购买信息
                purchaseInfoCard
                
                // 使用统计
                usageStatisticsCard
            }
            .padding(24)
        }
        .background(AppColors.surfaceBackground)
        .navigationTitle(item.categoryEnum?.rawValue ?? "衣服详情")
        .sheet(isPresented: $showImageViewer) {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                ImageViewer(image: image, isPresented: $showImageViewer)
            }
        }
    }
    
    // MARK: - 图片区域
    
    private var imageSection: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity, maxHeight: 320)
                    .clipped()
                    .cornerRadius(20)
                    .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
                    .onTapGesture {
                        showImageViewer = true
                    }
                    .hoverEffect()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "photo")
                        .font(.system(size: 64))
                        .foregroundStyle(AppColors.gradientPrimary)
                    Text("暂无图片")
                        .font(AppFonts.body())
                        .foregroundColor(.secondary)
                }
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial)
                .cornerRadius(20)
            }
        }
    }
    
    // MARK: - 基本信息卡片
    
    private var basicInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("基本信息", icon: "info.circle")
            
            VStack(spacing: 12) {
                // 类别
                HStack {
                    Text("类别")
                        .foregroundColor(.secondary)
                    Spacer()
                    Picker("", selection: categoryBinding) {
                        ForEach(ClothingCategory.allCases, id: \.identifier) { cat in
                            Text(cat.rawValue).tag(cat.identifier)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)
                }
                
                Divider()
                
                // 子类别
                HStack {
                    Text("子类别")
                        .foregroundColor(.secondary)
                    Spacer()
                    TextField("如:T恤、衬衫", text: subCategoryBinding)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 150)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { save() }
                }
                
                Divider()
                
                // 品牌
                HStack {
                    Text("品牌")
                        .foregroundColor(.secondary)
                    Spacer()
                    TextField("可选", text: brandBinding)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 150)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { save() }
                }
            }
            .font(AppFonts.body())
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    // MARK: - 季节和颜色卡片
    
    private var seasonColorCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            // 季节
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader("适用季节", icon: "leaf")
                
                HStack(spacing: 10) {
                    ForEach(Season.allCases, id: \.identifier) { season in
                        Toggle(season.rawValue, isOn: seasonBinding(for: season))
                            .toggleStyle(.button)
                            .tint(AppColors.primary)
                    }
                }
            }
            
            Divider()
            
            // 颜色
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader("颜色", icon: "paintpalette")
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 75))], spacing: 8) {
                    ForEach(ClothingColor.allCases, id: \.identifier) { color in
                        Toggle(color.rawValue, isOn: colorBinding(for: color))
                            .toggleStyle(.button)
                            .tint(AppColors.primary)
                    }
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    // MARK: - 材质卡片
    
    private var materialCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("材质", icon: "scissors")
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 75))], spacing: 8) {
                ForEach(ClothingMaterial.allCases, id: \.identifier) { material in
                    Toggle(material.rawValue, isOn: materialBinding(for: material))
                        .toggleStyle(.button)
                        .tint(AppColors.primary)
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    // MARK: - 购买信息卡片
    
    private var purchaseInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("购买信息", icon: "cart")
            
            VStack(spacing: 12) {
                // 购买日期
                HStack {
                    Text("购买日期")
                        .foregroundColor(.secondary)
                    Spacer()
                    if item.purchaseDate != nil {
                        DatePicker("", selection: purchaseDateBinding, displayedComponents: .date)
                            .labelsHidden()
                        Button(action: { item.purchaseDate = nil; save() }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button("设置日期") {
                            item.purchaseDate = Date()
                            save()
                        }
                        .buttonStyle(.bordered)
                    }
                }
                
                Divider()
                
                // 购买地点
                HStack {
                    Text("购买地点")
                        .foregroundColor(.secondary)
                    Spacer()
                    TextField("可选", text: purchaseLocationBinding)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 150)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { save() }
                }
                
                Divider()
                
                // 价格
                HStack {
                    Text("价格")
                        .foregroundColor(.secondary)
                    Spacer()
                    HStack(spacing: 4) {
                        Text("¥")
                            .foregroundColor(.secondary)
                        TextField("0.00", text: priceBinding)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                            .multilineTextAlignment(.trailing)
                            .onSubmit { save() }
                    }
                }
            }
            .font(AppFonts.body())
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    // MARK: - 使用统计卡片
    
    private var usageStatisticsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("使用统计", icon: "chart.bar")
            
            VStack(spacing: 12) {
                // 穿着次数
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("穿着次数")
                            .foregroundColor(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(item.wearCount)")
                                .font(AppFonts.title(32))
                                .foregroundStyle(AppColors.gradientPrimary)
                            Text("次")
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    Button(action: {
                        item.recordWear()
                        save()
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("记录穿着")
                        }
                        .font(AppFonts.headline())
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(AppColors.gradientSecondary)
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                    .hoverEffect()
                }
                
                Divider()
                
                // 其他统计
                VStack(spacing: 8) {
                    if let lastWornAt = item.lastWornAt {
                        InfoRow("最后穿着", value: lastWornAt.formatted(date: .abbreviated, time: .omitted))
                    }
                    
                    if let days = item.daysSinceLastWorn {
                        InfoRow(
                            "距今天数",
                            value: "\(days) 天",
                            valueColor: days > 90 ? AppColors.danger : .secondary
                        )
                    }
                    
                    if let cpw = item.costPerWear {
                        InfoRow(
                            "单次成本",
                            value: String(format: "¥%.2f", cpw),
                            valueColor: item.isGoodValue ? AppColors.success : .secondary
                        )
                    }
                    
                    if let createdAt = item.createdAt {
                        InfoRow("添加时间", value: createdAt.formatted(date: .abbreviated, time: .omitted))
                    }
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
    }
    
    // MARK: - Bindings
    
    private var categoryBinding: Binding<String> {
        Binding(
            get: { item.category ?? "top" },
            set: { item.category = $0; save() }
        )
    }
    
    private var subCategoryBinding: Binding<String> {
        Binding(
            get: { item.subCategory ?? "" },
            set: { item.subCategory = $0.isEmpty ? nil : $0 }
        )
    }
    
    private var brandBinding: Binding<String> {
        Binding(
            get: { item.brand ?? "" },
            set: { item.brand = $0.isEmpty ? nil : $0 }
        )
    }
    
    private func seasonBinding(for season: Season) -> Binding<Bool> {
        Binding(
            get: { item.season.contains(season.identifier) },
            set: { isOn in
                var seasons = item.season
                if isOn {
                    if !seasons.contains(season.identifier) {
                        seasons.append(season.identifier)
                    }
                } else {
                    seasons.removeAll { $0 == season.identifier }
                }
                item.season = seasons
                save()
            }
        )
    }
    
    private func colorBinding(for color: ClothingColor) -> Binding<Bool> {
        Binding(
            get: { item.colors.contains(color.identifier) },
            set: { isOn in
                var colors = item.colors
                if isOn {
                    if !colors.contains(color.identifier) {
                        colors.append(color.identifier)
                    }
                } else {
                    colors.removeAll { $0 == color.identifier }
                }
                item.colors = colors
                save()
            }
        )
    }
    
    private func materialBinding(for material: ClothingMaterial) -> Binding<Bool> {
        Binding(
            get: { item.materials.contains(material.identifier) },
            set: { isOn in
                var materials = item.materials
                if isOn {
                    if !materials.contains(material.identifier) {
                        materials.append(material.identifier)
                    }
                } else {
                    materials.removeAll { $0 == material.identifier }
                }
                item.materials = materials
                save()
            }
        )
    }
    
    private var purchaseDateBinding: Binding<Date> {
        Binding(
            get: { item.purchaseDate ?? Date() },
            set: { item.purchaseDate = $0; save() }
        )
    }
    
    private var purchaseLocationBinding: Binding<String> {
        Binding(
            get: { item.purchaseLocation ?? "" },
            set: { item.purchaseLocation = $0.isEmpty ? nil : $0 }
        )
    }
    
    private var priceBinding: Binding<String> {
        Binding(
            get: { item.price > 0 ? String(format: "%.2f", item.price) : "" },
            set: { newValue in
                if let value = Double(newValue), value > 0 {
                    item.price = value
                } else {
                    item.price = 0
                }
            }
        )
    }
    
    // MARK: - 保存
    
    private func save() {
        do {
            try viewContext.save()
        } catch {
            print("保存失败: \(error)")
        }
    }
}
