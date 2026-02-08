//
//  ClothesListComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - 缩略图视图
struct ClothingThumbnailView: View {
    let item: ClothingItem
    var animation: Namespace.ID? = nil
    
    var body: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                if let animation = animation {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .matchedGeometryEffect(id: "thumb-\(item.objectID)", in: animation)
                } else {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                }
            } else {
                ZStack {
                    LinearGradient(
                        colors: [AppColors.primary.opacity(0.5), AppColors.secondary.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "tshirt.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                }
            }
        }
        .frame(width: 60, height: 60)
        .cornerRadius(14)
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.3), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

// MARK: - 增强版衣物行
struct EnhancedClothingRow: View {
    let item: ClothingItem
    var animation: Namespace.ID
    var index: Int = 0
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 16) {
            ClothingThumbnailView(item: item, animation: animation)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(item.categoryEnum?.rawValue ?? "未分类")
                        .font(AppFonts.headline())
                        .foregroundColor(.primary)
                    
                    if let subCategory = item.subCategory, !subCategory.isEmpty {
                        Text("·").foregroundColor(.secondary)
                        Text(subCategory).font(AppFonts.body()).foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: 12) {
                    if !item.colors.isEmpty {
                        HStack(spacing: -4) {
                            ForEach(item.colors.prefix(4), id: \.self) { colorId in
                                Circle()
                                    .fill(ColorMapping.color(for: colorId))
                                    .frame(width: 16, height: 16)
                                    .overlay(Circle().stroke(Color.primary.opacity(0.15), lineWidth: 1))
                            }
                        }
                    }
                    
                    if let brand = item.brand, !brand.isEmpty {
                        Label(brand, systemImage: "tag.fill").font(AppFonts.caption()).foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    if item.wearCount > 0 {
                        Label("\(item.wearCount)", systemImage: "flame.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.orange)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Capsule().fill(Color.orange.opacity(0.15)))
                    }
                }
            }
        }
        .padding(.vertical, 8).padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 12).fill(isHovered ? AppColors.primary.opacity(0.08) : Color.clear))
        .onHover { isHovered = $0 }
        .contextMenu {
            Button { item.recordWear(); try? item.managedObjectContext?.save() } label: { Label("记录今日穿着", systemImage: "plus.circle") }
            Divider()
            Button { deleteItem() } label: { Label("删除", systemImage: "trash") }.foregroundColor(.red)
        }
    }
    
    private func deleteItem() {
        if let context = item.managedObjectContext {
            if let imagePath = item.imagePath { ImageManager.shared.deleteImage(relativePath: imagePath) }
            context.delete(item)
            try? context.save()
        }
    }
}

// MARK: - Grid Card
struct GridClothingCard: View {
    let item: ClothingItem
    var animation: Namespace.ID
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if let imagePath = item.imagePath, let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(nsImage: image).resizable().aspectRatio(contentMode: .fill).frame(height: 180).clipped()
                } else {
                    Rectangle().fill(Color.gray.opacity(0.1)).frame(height: 180)
                }
                
                if item.wearCount > 0 {
                    Label("\(item.wearCount)", systemImage: "flame.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white).padding(6).background(Color.orange.opacity(0.8)).clipShape(Capsule()).padding(8)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
            VStack(alignment: .leading, spacing: 6) {
                Text(item.subCategory ?? item.categoryEnum?.rawValue ?? "未分类").font(AppFonts.headline(15)).lineLimit(1)
                HStack {
                    if !item.colors.isEmpty {
                        HStack(spacing: -6) {
                            ForEach(item.colors.prefix(3), id: \.self) { colorId in
                                Circle().fill(ColorMapping.color(for: colorId)).frame(width: 14, height: 14).overlay(Circle().stroke(.background, lineWidth: 1.5))
                            }
                        }
                    }
                    Spacer()
                    if item.price > 0 { Text(item.priceText).font(AppFonts.mono(12)).foregroundColor(AppColors.primary.opacity(0.8)) }
                }
            }
            .padding(12)
        }
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5)).background(.ultraThinMaterial).cornerRadius(16)
    }
}
