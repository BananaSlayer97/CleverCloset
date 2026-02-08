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
    var animation: Namespace.ID
    
    @State private var showImageViewer = false
    @State private var atmosphereColor: Color = .clear
    @Environment(\.colorScheme) var colorScheme
    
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
                
                // 服役记录 (新功能)
                serviceRecordSection
            }
            .padding(24)
        }
        .background {
            VisualColorService.shared.getAtmosphereTint(for: atmosphereColor, isDark: colorScheme == .dark)
                .ignoresSafeArea()
        }
        .background(AppColors.surfaceBackground.opacity(0.8))
        .sheet(isPresented: $showImageViewer) {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                ImageViewer(image: image, isPresented: $showImageViewer)
            }
        }
        .task(id: item.imagePath) {
            if let path = item.imagePath {
                atmosphereColor = await VisualColorService.shared.extractDominantColor(from: path)
            } else {
                atmosphereColor = .clear
            }
        }
    }
    
    // MARK: - 图片区域
    
    private var imageSection: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                ZStack(alignment: .bottomTrailing) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: 400)
                        .liquidGlassBackground(radius: 24)
                        .onTapGesture {
                            showImageViewer = true
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.3), Color.clear],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                    
                    // 查看大图按钮
                    Button(action: { showImageViewer = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                            Text("查看大图")
                        }
                        .font(AppFonts.caption())
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial)
                        .background(Color.black.opacity(0.3))
                        .cornerRadius(20)
                    }
                    .buttonStyle(.plain)
                    .padding(16)
                }
                .floatingEffect()
            } else {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(AppColors.gradientPrimary)
                            .frame(width: 100, height: 100)
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 44))
                            .foregroundColor(.white)
                    }
                    Text("暂无图片")
                        .font(AppFonts.headline())
                        .foregroundColor(.secondary)
                    Text("点击上方添加图片")
                        .font(AppFonts.caption())
                        .foregroundColor(.secondary.opacity(0.7))
                }
                .frame(height: 280)
                .frame(maxWidth: .infinity)
                .liquidGlassBackground(radius: 24)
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
                        SeasonTagButton(
                            season: season,
                            isSelected: item.season.contains(season.identifier),
                            action: {
                                toggleSeason(season)
                            }
                        )
                    }
                }
            }
            
            Divider()
            
            // 颜色
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader("颜色", icon: "paintpalette")
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 8) {
                    ForEach(ClothingColor.allCases, id: \.identifier) { color in
                        ColorTagButton(
                            color: color,
                            isSelected: item.colors.contains(color.identifier),
                            action: {
                                toggleColor(color)
                            }
                        )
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
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(ClothingMaterial.allCases, id: \.identifier) { material in
                    MaterialTagButton(
                        material: material,
                        isSelected: item.materials.contains(material.identifier),
                        action: {
                            toggleMaterial(material)
                        }
                    )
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
                    .floatingEffect()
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
                    
                    // ✨ 拥有天数
                    if item.daysOwned > 0 {
                        InfoRow(
                            "拥有时长",
                            value: item.daysOwnedText,
                            valueColor: .secondary
                        )
                    }
                    
                    // ✨ 每天成本
                    if item.costPerDay > 0 {
                        InfoRow(
                            "每天成本",
                            value: item.costPerDayText,
                            valueColor: item.costPerDay < 1.0 ? AppColors.success : .secondary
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
    
    // MARK: - 服役记录
    
    private var serviceRecordSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader("服役记录", icon: "clock.arrow.circlepath")
            
            if item.outfitRecords.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("尚无穿着记录")
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 20)
                    Spacer()
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(item.outfitRecords.prefix(10).enumerated()), id: \.offset) { index, record in
                        HStack(alignment: .top, spacing: 16) {
                            // 时间轴线
                            VStack(spacing: 0) {
                                Circle()
                                    .fill(index == 0 ? AppColors.primary : .secondary.opacity(0.5))
                                    .frame(width: 8, height: 8)
                                    .padding(.top, 4)
                                
                                if index != item.outfitRecords.prefix(10).count - 1 {
                                    Rectangle()
                                        .fill(Color.secondary.opacity(0.2))
                                        .frame(width: 2)
                                        .frame(maxHeight: .infinity)
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(record.date?.formatted(date: .abbreviated, time: .omitted) ?? "未知日期")
                                    .font(AppFonts.headline(14))
                                
                                if let note = record.note, !note.isEmpty {
                                    Text(note)
                                        .font(AppFonts.caption())
                                        .foregroundColor(.secondary)
                                }
                                
                                // 穿搭包含的其他单品 (排除当前单品)
                                let otherItems = record.items?.allObjects as? [ClothingItem] ?? []
                                let filtered = otherItems.filter { $0.id != item.id }
                                
                                if !filtered.isEmpty {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(filtered) { other in
                                                ClothingThumbnailView(item: other, animation: animation)
                                                    .frame(width: 32, height: 32)
                                                    .cornerRadius(6)
                                            }
                                        }
                                    }
                                    .padding(.top, 4)
                                }
                            }
                            .padding(.bottom, 20)
                        }
                    }
                    
                    if item.outfitRecords.count > 10 {
                        Text("及其他 \(item.outfitRecords.count - 10) 条记录")
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                            .padding(.leading, 24)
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
                // 允许空字符串和部分输入（如 "1." 或 "12."）
                if newValue.isEmpty {
                    item.price = 0
                } else if let value = Double(newValue) {
                    item.price = max(0, value)
                }
                // 如果无法转换（如 "1." 或 "12."），不做任何操作，保持输入状态
            }
        )
    }
    
    // MARK: - 保存
    
    private func save() {
        do {
            try viewContext.save()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: "更新衣物详情")
        }
    }
    
    // MARK: - Toggle 方法
    
    private func toggleSeason(_ season: Season) {
        var seasons = item.season
        if seasons.contains(season.identifier) {
            seasons.removeAll { $0 == season.identifier }
        } else {
            seasons.append(season.identifier)
        }
        item.season = seasons
        save()
    }
    
    private func toggleColor(_ color: ClothingColor) {
        var colors = item.colors
        if colors.contains(color.identifier) {
            colors.removeAll { $0 == color.identifier }
        } else {
            colors.append(color.identifier)
        }
        item.colors = colors
        save()
    }
    
    private func toggleMaterial(_ material: ClothingMaterial) {
        var materials = item.materials
        if materials.contains(material.identifier) {
            materials.removeAll { $0 == material.identifier }
        } else {
            materials.append(material.identifier)
        }
        item.materials = materials
        save()
    }
}
