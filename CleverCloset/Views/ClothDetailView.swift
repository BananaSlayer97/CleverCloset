//
//  ClothDetailView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

struct ClothDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var item: ClothingItem
    var animation: Namespace.ID
    
    @State private var showImageViewer = false
    @State private var atmosphereColor: Color = .clear
    @Environment(\.colorScheme) var colorScheme
    
    // 3D 扫描相关状态
    @State private var showScanner = false
    @State private var show3DViewer = false
    @State private var has3DModel = false
    @State private var is3DMode = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                imageSection
                
                BasicInfoCard(
                    category: categoryBinding,
                    subCategory: subCategoryBinding,
                    brand: brandBinding,
                    onSave: { save() }
                )
                
                seasonColorCard
                
                materialCard
                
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
        }
        // 3D 扫描器 Sheet
        .sheet(isPresented: $showScanner) {
            if let id = item.id {
                ObjectCaptureContainer(isPresented: $showScanner, itemID: id) {
                    // 扫描完成回调
                    check3DModelStatus()
                    is3DMode = true
                }
            }
        }
        .onAppear {
            check3DModelStatus()
        }
        .task(id: item.imagePath) {
            if let path = item.imagePath {
                atmosphereColor = await VisualColorService.shared.extractDominantColor(from: path)
            }
        }
    }
    
    // MARK: - 精简后的内部视图
    
    private var imageSection: some View {
        Group {
            if is3DMode, let id = item.id, ModelManager.shared.modelExists(for: id) {
                // 3D 模式
                ZStack(alignment: .bottomTrailing) {
                    InteractiveModelViewer(modelURL: ModelManager.shared.modelURL(for: id))
                        .frame(height: 400)
                        .cornerRadius(24)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                    
                    // 切换回 2D
                    Button(action: { is3DMode = false }) {
                        Label("2D", systemImage: "photo")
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
                        .frame(height: 400)
                        .liquidGlassBackground(radius: 24)
                        .onTapGesture { showImageViewer = true }
                    
                    HStack(spacing: 8) {
                        // 3D 开关 / 扫描按钮
                        if has3DModel {
                            Button(action: { is3DMode = true }) {
                                Label("3D", systemImage: "cube.transparent")
                                    .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                    .background(.ultraThinMaterial).background(Color.blue.opacity(0.5)).cornerRadius(20)
                            }
                        } else {
                            Button(action: { showScanner = true }) {
                                Label("扫描 3D", systemImage: "arkit")
                                    .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                    .background(.ultraThinMaterial).background(Color.black.opacity(0.3)).cornerRadius(20)
                            }
                        }
                        
                        Button(action: { showImageViewer = true }) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(AppFonts.caption()).foregroundColor(.white).padding(8)
                                .background(.ultraThinMaterial).background(Color.black.opacity(0.3)).clipShape(Circle())
                        }
                    }
                    .buttonStyle(.plain).padding(16)
                }
                .floatingEffect()
            } else {
                EmptyStateView(icon: "photo", title: "暂无图片", description: "点击上方添加图片")
                    .frame(height: 280).liquidGlassBackground(radius: 24)
            }
        }
    }
    
    private func check3DModelStatus() {
        if let id = item.id {
            has3DModel = ModelManager.shared.modelExists(for: id)
        }
    }
    
    private var seasonColorCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader("适用季节", icon: "leaf")
                HStack(spacing: 10) {
                    ForEach(Season.allCases, id: \.identifier) { season in
                        SeasonTagButton(season: season, isSelected: item.season.contains(season.identifier), action: { toggleSeason(season) })
                    }
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader("颜色", icon: "paintpalette")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 8) {
                    ForEach(ClothingColor.allCases, id: \.identifier) { color in
                        ColorTagButton(color: color, isSelected: item.colors.contains(color.identifier), action: { toggleColor(color) })
                    }
                }
            }
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
    }
    
    private var materialCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("材质", icon: "scissors")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(ClothingMaterial.allCases, id: \.identifier) { material in
                    MaterialTagButton(material: material, isSelected: item.materials.contains(material.identifier), action: { toggleMaterial(material) })
                }
            }
        }
        .padding(20).background(.ultraThinMaterial).cornerRadius(20)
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
        try? viewContext.save()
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
}
