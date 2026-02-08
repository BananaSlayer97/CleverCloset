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
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 图片区域
                imageSection
                
                // 编辑表单
                Form {
                    // 基本信息
                    basicInfoSection
                    
                    // 季节选择
                    seasonSection
                    
                    // 颜色选择
                    colorSection
                    
                    // 材质选择
                    materialSection
                    
                    // 购买信息
                    purchaseInfoSection
                    
                    // 使用统计
                    usageStatisticsSection
                }
                .formStyle(.grouped)
            }
            .padding()
        }
        .navigationTitle(item.categoryEnum?.rawValue ?? "衣服详情")
    }
    
    // MARK: - 图片区域
    
    private var imageSection: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 250)
                    .cornerRadius(12)
                    .shadow(radius: 4)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "tshirt")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary)
                    Text("暂无图片")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(height: 150)
                .frame(maxWidth: .infinity)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(12)
            }
        }
    }
    
    // MARK: - 基本信息
    
    private var basicInfoSection: some View {
        Section("基本信息") {
            // 类别（Picker）
            Picker("类别", selection: categoryBinding) {
                ForEach(ClothingCategory.allCases, id: \.identifier) { cat in
                    Text(cat.rawValue).tag(cat.identifier)
                }
            }
            
            // 子类别（TextField）
            HStack {
                Text("子类别")
                Spacer()
                TextField("如：T恤、衬衫", text: subCategoryBinding)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 200)
                    .multilineTextAlignment(.trailing)
                    .onSubmit { save() }
            }
            
            // 品牌（TextField）
            HStack {
                Text("品牌")
                Spacer()
                TextField("可选", text: brandBinding)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 200)
                    .multilineTextAlignment(.trailing)
                    .onSubmit { save() }
            }
        }
    }
    
    // MARK: - 季节选择（多选）
    
    private var seasonSection: some View {
        Section("适用季节") {
            HStack(spacing: 12) {
                ForEach(Season.allCases, id: \.identifier) { season in
                    Toggle(season.rawValue, isOn: seasonBinding(for: season))
                        .toggleStyle(.button)
                }
            }
        }
    }
    
    // MARK: - 颜色选择（多选）
    
    private var colorSection: some View {
        Section("颜色") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 8) {
                ForEach(ClothingColor.allCases, id: \.identifier) { color in
                    Toggle(color.rawValue, isOn: colorBinding(for: color))
                        .toggleStyle(.button)
                        .buttonStyle(.bordered)
                }
            }
        }
    }
    
    // MARK: - 材质选择（多选）
    
    private var materialSection: some View {
        Section("材质") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 8) {
                ForEach(ClothingMaterial.allCases, id: \.identifier) { material in
                    Toggle(material.rawValue, isOn: materialBinding(for: material))
                        .toggleStyle(.button)
                        .buttonStyle(.bordered)
                }
            }
        }
    }
    
    // MARK: - 购买信息
    
    private var purchaseInfoSection: some View {
        Section("购买信息") {
            // 购买日期（可空）
            HStack {
                Text("购买日期")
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
            
            // 购买地点（TextField）
            HStack {
                Text("购买地点")
                Spacer()
                TextField("可选", text: purchaseLocationBinding)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 200)
                    .multilineTextAlignment(.trailing)
                    .onSubmit { save() }
            }
            
            // 价格（可空）
            HStack {
                Text("价格")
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
    }
    
    // MARK: - 使用统计
    
    private var usageStatisticsSection: some View {
        Section("使用统计") {
            LabeledContent("穿着次数") {
                HStack {
                    Text("\(item.wearCount) 次")
                    Spacer()
                    Button("记录穿着") {
                        item.recordWear()
                        save()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            
            if let lastWornAt = item.lastWornAt {
                LabeledContent("最后穿着") {
                    Text(lastWornAt, style: .date)
                }
            }
            
            if let days = item.daysSinceLastWorn {
                LabeledContent("距今天数") {
                    Text("\(days) 天")
                        .foregroundColor(days > 90 ? .red : .secondary)
                }
            }
            
            if let cpw = item.costPerWear {
                LabeledContent("单次成本") {
                    Text(String(format: "¥%.2f", cpw))
                        .foregroundColor(item.isGoodValue ? .green : .secondary)
                }
            }
            
            if let createdAt = item.createdAt {
                LabeledContent("添加时间") {
                    Text(createdAt, style: .date)
                }
            }
        }
    }
    
    // MARK: - Bindings（双向绑定 + 自动保存）
    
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
