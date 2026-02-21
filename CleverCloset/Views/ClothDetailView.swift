//
//  ClothDetailView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

struct ClothDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var item: ClothingItem
    var animation: Namespace.ID
    
    @State private var showImageViewer = false
    @State private var atmosphereColor: Color = .clear
    @State private var isRemovingBackground = false
    @Environment(\.colorScheme) var colorScheme
    
    // 3D 扫描相关状态
    @State private var showScanner = false
    @State private var show3DViewer = false
    @State private var has3DModel = false
    @State private var is3DMode = false
    @State private var showOutfitCanvas = false
    
    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 16) {
                    imageSection
                
                BasicInfoCard(
                    category: categoryBinding,
                    subCategory: subCategoryBinding,
                    brand: brandBinding,
                    onSave: { save() }
                )
                
                seasonColorCard
                
                aiInsightCard
                
                materialCard
                
                if !item.materials.isEmpty {
                    careGuideCard
                }
                
                if !inspirationOutfits.isEmpty {
                    inspirationSection
                }
                
                PurchaseInfoCard(
                    purchaseDate: purchaseDateBinding,
                    purchaseLocation: purchaseLocationBinding,
                    price: priceBinding,
                    onSave: { save() }
                )
                
                UsageStatisticsCard(item: item, onRecordWear: {
                    item.recordWear()
                    save()
                })
                
                ServiceRecordSection(
                    records: item.outfitRecords,
                    currentItemId: item.id,
                    thumbnailAnimation: animation
                )
            }
            .padding(16)
        }
        .background {
            ZStack {
                AppColors.surfaceBackground.opacity(0.95)
                
                // 动态沉浸式配色 (基于提取的主色调)
                if let hexString = item.colors.first(where: { $0.hasPrefix("#") }) {
                    let baseColor = Color(hex: hexString)
                    RadialGradient(
                        colors: [baseColor.opacity(0.5), baseColor.opacity(0.15), .clear],
                        center: .top,
                        startRadius: 0,
                        endRadius: 600
                    )
                    .ignoresSafeArea()
                    
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .ignoresSafeArea()
                } else if let palette = colorPalette {
                    LinearGradient(colors: [palette.primary.opacity(0.15), palette.secondary.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .ignoresSafeArea()
                } else {
                    VisualColorService.shared.getAtmosphereTint(for: atmosphereColor, isDark: colorScheme == .dark)
                        .opacity(0.5)
                        .ignoresSafeArea()
                }
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showImageViewer) {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                ImageViewer(image: image, isPresented: $showImageViewer)
            }
        }
        .overlay {
            if showOutfitCanvas {
                AddOutfitRecordView(preSelectedItems: [item], animation: animation) {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        showOutfitCanvas = false
                    }
                }
                .transition(.opacity)
                .zIndex(100)
            }
        }
        
        // 3D 扫描器 Sheet
        .sheet(isPresented: $showScanner) {
            let id = item.id
            ObjectCaptureContainer(isPresented: $showScanner, itemID: id) {
                // 扫描完成回调
                check3DModelStatus()
                is3DMode = true
            }
        }
        .onAppear {
            check3DModelStatus()
            loadInspiration()
        }
            .task(id: item.imagePath) {
                // 如果已经有直接绑定的 Hex 颜色，跳过二次图像分析
                if item.colors.contains(where: { $0.hasPrefix("#") }) { return }
                
                if let path = item.imagePath {
                   if let image = ImageManager.shared.loadImage(relativePath: path) {
                       let palette = await ImageAnalysisService.shared.extractColorPalette(from: image)
                       await MainActor.run {
                           withAnimation {
                               self.colorPalette = palette
                           }
                       }
                   }
                }
            }
            
            if isRemovingBackground {
                Color.black.opacity(0.3).ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                    Text("AI 正在处理...")
                        .font(AppFonts.headline())
                        .foregroundColor(.white)
                }
            }
        }
    }
    
    // MARK: - 新增状态
    @State private var colorPalette: ImageAnalysisService.ColorPalette?
    @State private var inspirationOutfits: [OutfitRecommendation] = []
    
    // MARK: - 新增版块
    
    private var inspirationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(L10n.Detail.inspiration, icon: "sparkles")
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(inspirationOutfits) { outfit in
                        VStack(alignment: .leading) {
                            HStack(spacing: -8) {
                                ForEach(outfit.items.prefix(3)) { item in
                                    if let path = item.imagePath, let img = ImageManager.shared.loadImage(relativePath: path) {
                                        Image(platformImage: img)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 40, height: 40)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                                    }
                                }
                            }
                            Text(outfit.reason)
                                .font(AppFonts.caption())
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        .padding(12)
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                        .frame(width: 160)
                    }
                }
            }
        }
        .padding(12).background(.ultraThinMaterial).cornerRadius(16)
    }
    
    private var aiInsightCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(L10n.Detail.aiDescription, icon: "sparkles")
            
            if let desc = item.aiDescription, !desc.isEmpty {
                Text(desc)
                    .font(AppFonts.body(15))
                    .foregroundColor(.primary.opacity(0.9))
                    .padding(16)
                    .background(Color.secondary.opacity(0.05))
                    .cornerRadius(16)
            }
            
            FlowLayout(spacing: 10) {
                if let style = item.style, !style.isEmpty {
                    attributeTag(style, icon: "tag.fill")
                }
                if let fit = item.fit, !fit.isEmpty {
                    attributeTag(fit, icon: "person.fill")
                }
                if let pattern = item.pattern, !pattern.isEmpty {
                    attributeTag(pattern, icon: "square.grid.2x2")
                }
                ForEach(item.occasion, id: \.self) { occ in
                    attributeTag(occ, icon: "mappin.and.ellipse")
                }
            }
        }
        .padding(12).background(.ultraThinMaterial).cornerRadius(16)
    }
    
    private func attributeTag(_ text: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(AppFonts.caption(11))
            Text(text).font(AppFonts.caption())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppColors.primary.opacity(0.1))
        .foregroundColor(AppColors.primary)
        .cornerRadius(20)
    }
    
    private var careGuideCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(L10n.Detail.careGuide, icon: "washingmachine.fill")
            
            ForEach(item.materials, id: \.self) { materialID in
                if let material = ClothingMaterial(rawValue: materialID) {
                    HStack(alignment: .top) {
                        Text(material.displayName)
                            .font(AppFonts.body().weight(.bold))
                            .frame(width: 50, alignment: .leading)
                        Text(material.careInstructions)
                            .font(AppFonts.body())
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(12).background(.ultraThinMaterial).cornerRadius(16)
    }
    
    private func loadInspiration() {
        Task {
            // 获取简单的推荐，强制包含当前单品
            // 注意：这里需要 fetch 数据库里其他衣服，我们假设 Service 能处理
            // 为简化演示，我们尝试调用 Service。但 Service 需要 [ClothingItem] 数组
            // 真实场景下，View 不应该直接 fetch all items。这里我们暂时略过 fetch 逻辑，
            // 假设 Service 有内部缓存或者我们只做演示
            
             // 实际上，我们需要获取上下文中的所有 items 传给 Service
             // 这里通过 request 获取
             let request = FetchDescriptor<ClothingItem>()
             if let allItems = try? modelContext.fetch(request) {
                 let recs = await OutfitRecommendationService.shared.generateRecommendations(
                    weather: try? await WeatherService.shared.getCurrentWeather(),
                    items: allItems,
                    recentRecords: [], // 暂不考虑历史，只看搭配
                    count: 3,
                    lockedItem: item
                 )
                 await MainActor.run {
                     self.inspirationOutfits = recs
                 }
             }
        }
    }
    
    // MARK: - 精简后的内部视图
    
    private var imageSection: some View {
        Group {
            let id = item.id
            if is3DMode, ModelManager.shared.modelExists(for: id) {
                // 3D 模式
                ZStack(alignment: .bottomTrailing) {
                    InteractiveModelViewer(modelURL: ModelManager.shared.modelURL(for: id))
                        .frame(height: 320)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                    
                    // 切换回 2D
                    Button(action: { is3DMode = false }) {
                        Label(L10n.Detail.mode2D, systemImage: "photo")
                            .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                            .background(.ultraThinMaterial).background(Color.black.opacity(0.3)).cornerRadius(20)
                    }
                    .buttonStyle(.plain).padding(16)
                }
                .floatingEffect()
            } else if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                // 2.5D 模式
                ZStack(alignment: .bottomTrailing) {
                    ParallaxImageView(image: image)
                        .matchedGeometryEffect(id: "thumb-\(item.id)", in: animation)
                        .frame(height: 320)
                        .liquidGlassBackground(radius: 16)
                        .onTapGesture { showImageViewer = true }
                    
                    HStack(spacing: 8) {
                        // 3D 开关 / 扫描按钮
                        if has3DModel {
                            Button(action: { is3DMode = true }) {
                                Label(L10n.Detail.mode3D, systemImage: "cube.transparent")
                                    .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                    .background(.ultraThinMaterial).background(Color.blue.opacity(0.5)).cornerRadius(20)
                            }
                        } else {
                            Button(action: { showScanner = true }) {
                                Label(L10n.Detail.scan3D, systemImage: "arkit")
                                    .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                    .background(.ultraThinMaterial).background(Color.black.opacity(0.3)).cornerRadius(20)
                            }
                        }
                        
                        Button(action: { showImageViewer = true }) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                .background(.ultraThinMaterial).background(Color.black.opacity(0.3)).clipShape(Circle())
                        }
                        
                        Button(action: { withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { showOutfitCanvas = true } }) {
                            Label("搭配", systemImage: "plus.rectangle.on.rectangle")
                                .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                .background(.ultraThinMaterial).background(Color.orange.opacity(0.8)).cornerRadius(20)
                        }
                        
                        // Background Removal Button
                        Button(action: performBackgroundRemoval) {
                            if isRemovingBackground {
                                ProgressView().controlSize(.small).padding(8)
                            } else {
                                Image(systemName: item.cutoutImagePath == nil ? "scissors" : "arrow.uturn.backward")
                                    .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                            }
                        }
                        .background(.ultraThinMaterial)
                        .background(item.cutoutImagePath == nil ? Color.purple.opacity(0.5) : Color.black.opacity(0.3))
                        .clipShape(Circle())
                        .disabled(isRemovingBackground)
                    }
                    .buttonStyle(.plain).padding(16)
                }
                .floatingEffect()
            } else {
                EmptyStateView(icon: "photo", title: L10n.Detail.noPhoto, description: L10n.Detail.clickToAdd)
                    .frame(height: 280).liquidGlassBackground(radius: 24)
            }
        }
    }
    
    private func check3DModelStatus() {
        let id = item.id
        has3DModel = ModelManager.shared.modelExists(for: id)
    }
    
    private var seasonColorCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(L10n.AddClothing.seasons, icon: "leaf")
                HStack(spacing: 10) {
                    ForEach(Season.allCases, id: \.identifier) { season in
                        SeasonTagButton(season: season, isSelected: item.season.contains(season.identifier), action: { toggleSeason(season) })
                    }
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(L10n.AddClothing.colors, icon: "paintpalette")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 8) {
                    ForEach(ClothingColor.allCases, id: \.identifier) { color in
                        ColorTagButton(color: color, isSelected: item.colors.contains(color.identifier), action: { toggleColor(color) })
                    }
                }
            }
        }
        .padding(12).background(.ultraThinMaterial).cornerRadius(16)
    }
    
    private var materialCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(L10n.AddClothing.materials, icon: "scissors")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(ClothingMaterial.allCases, id: \.identifier) { material in
                    MaterialTagButton(material: material, isSelected: item.materials.contains(material.identifier), action: { toggleMaterial(material) })
                }
            }
        }
        .padding(12).background(.ultraThinMaterial).cornerRadius(16)
    }

    // MARK: - Bindings (保留逻辑以便同步)
    
    private var categoryBinding: Binding<String> {
        Binding(get: { item.category ?? "top" }, set: { item.category = $0; save() })
    }
    private var subCategoryBinding: Binding<String> {
        Binding(get: { item.subCategory ?? "" }, set: { item.subCategory = $0.isEmpty ? nil : $0 })
    }
    private var brandBinding: Binding<String> {
        Binding(get: { item.brand ?? "" }, set: { item.brand = $0.isEmpty ? nil : $0 })
    }
    private var purchaseDateBinding: Binding<Date?> {
        Binding(get: { item.purchaseDate }, set: { item.purchaseDate = $0; save() })
    }
    private var purchaseLocationBinding: Binding<String> {
        Binding(get: { item.purchaseLocation ?? "" }, set: { item.purchaseLocation = $0.isEmpty ? nil : $0 })
    }
    private var priceBinding: Binding<String> {
        Binding(get: { item.price > 0 ? String(format: "%.2f", item.price) : "" }, set: { if let v = Double($0) { item.price = max(0, v) } else if $0.isEmpty { item.price = 0 } })
    }
    
    private func save() {
        try? modelContext.save()
        Task { await SpotlightService.shared.indexItem(item) }
    }
    
    private func toggleSeason(_ season: Season) {
        var s = item.season
        if s.contains(season.identifier) { s.removeAll { $0 == season.identifier } }
        else { s.append(season.identifier) }
        item.season = s; save()
    }
    
    private func toggleColor(_ color: ClothingColor) {
        var c = item.colors
        if c.contains(color.identifier) { c.removeAll { $0 == color.identifier } }
        else { c.append(color.identifier) }
        item.colors = c; save()
    }
    
    private func toggleMaterial(_ material: ClothingMaterial) {
        var m = item.materials
        if m.contains(material.identifier) { m.removeAll { $0 == material.identifier } }
        else { m.append(material.identifier) }
        item.materials = m; save()
    }
    
    private func performBackgroundRemoval() {
        if item.cutoutImagePath != nil {
            // Toggle back to original if cutout already exists? 
            // Or just allow re-running. 
            // User requested it as a button, let's make it smarter.
            // If cutout exists, maybe we just show the cutout in the parity view or allow reset.
            // For now, let's implement the core removal logic.
        }
        
        guard let path = item.imagePath,
              let image = ImageManager.shared.loadImage(relativePath: path) else { return }
        
        isRemovingBackground = true
        Task {
            do {
                let processed = try await ImageProcessingService.shared.removeBackground(from: image)
                await MainActor.run {
                    if let newPath = ImageManager.shared.saveImage(processed) {
                        item.cutoutImagePath = newPath
                        save()
                        HapticManager.shared.success()
                        ThemeManager.shared.showToast("抠图成功！", type: .success)
                    }
                    isRemovingBackground = false
                }
            } catch {
                await MainActor.run {
                    ThemeManager.shared.showToast("抠图失败: \(error.localizedDescription)", type: .error)
                    isRemovingBackground = false
                }
            }
        }
    }
}
