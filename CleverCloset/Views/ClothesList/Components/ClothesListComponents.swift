//
//  ClothesListComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - 缩略图视图
struct ClothingThumbnailView: View {
    let item: ClothingItem
    var animation: Namespace.ID? = nil
    
    var body: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadThumbnail(relativePath: imagePath, pointSize: CGSize(width: 100, height: 100)) {
                if let animation = animation {
                    Image(platformImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .matchedGeometryEffect(id: "thumb-\(item.id)", in: animation)
                } else {
                    Image(platformImage: image)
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

// MARK: - 增强版衣物行 (Premium Card Style)
struct EnhancedClothingRow: View {
    let item: ClothingItem
    var animation: Namespace.ID
    var index: Int = 0
    
    @State private var isHovered = false
    @State private var isVisible = false
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        HStack(spacing: 16) {
            ClothingThumbnailView(item: item, animation: animation)
            
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(item.categoryEnum?.displayName ?? "未分类")
                        .font(AppFonts.headline(16))
                        .foregroundColor(AppColors.textPrimary)
                    
                    if let subCategory = item.subCategory, !subCategory.isEmpty {
                        Text("·").foregroundColor(.secondary)
                        Text(subCategory).font(AppFonts.body(14)).foregroundColor(AppColors.textSecondary)
                    }
                }
                
                HStack(spacing: 12) {
                    if !item.colors.isEmpty {
                        HStack(spacing: -4) {
                            ForEach(item.colors.prefix(4), id: \.self) { colorId in
                                Circle()
                                    .fill(ColorMapping.color(for: colorId))
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                            }
                        }
                    }
                    
                    if let brand = item.brand, !brand.isEmpty {
                        Text(brand)
                            .font(AppFonts.caption(12))
                            .foregroundColor(AppColors.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppColors.primary.opacity(0.08))
                            .cornerRadius(6)
                    }
                    
                    Spacer()
                    
                    if item.wearCount > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                            Text("\(item.wearCount)")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(Color.orange.opacity(0.1)))
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.3 : 0.05), radius: 8, x: 0, y: 4)
        )
        .padding(.vertical, 6).padding(.horizontal, 4)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .opacity(isVisible ? 1.0 : 0.0)
        .offset(y: isVisible ? 0 : 20)
        .animation(.spring(response: 0.3), value: isHovered)
        .onHover { isHovered = $0 }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(index) * 0.05)) {
                isVisible = true
            }
        }
        .contextMenu {
            Button { item.recordWear(); try? modelContext.save() } label: { Label("记录今日穿着", systemImage: "plus.circle") }
            Divider()
            Button { deleteItem() } label: { Label("删除", systemImage: "trash") }.foregroundColor(.red)
        }
    }
    
    private func deleteItem() {
        HapticManager.shared.rigid()
        if let imagePath = item.imagePath { ImageManager.shared.deleteImage(relativePath: imagePath) }
        let idToUnindex = item.id
        modelContext.delete(item)
        try? modelContext.save()
        Task { await SpotlightService.shared.unindexItem(id: idToUnindex) }
    }
}

// MARK: - Grid Card (Premium Style)
struct GridClothingCard: View {
    let item: ClothingItem
    var animation: Namespace.ID
    var index: Int = 0
    
    @State private var isVisible = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if let imagePath = item.imagePath, let image = ImageManager.shared.loadThumbnail(relativePath: imagePath, pointSize: CGSize(width: 250, height: 350)) {
                    Image(platformImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(minWidth: 0, maxWidth: .infinity)
                        .aspectRatio(3/4, contentMode: .fit) // Fashion standard ratio
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.1))
                        .aspectRatio(3/4, contentMode: .fit)
                        .overlay(Image(systemName: "tshirt").font(.largeTitle).foregroundColor(.secondary))
                }
                
                // Gradient Overlay for text readability
                LinearGradient(
                    colors: [.black.opacity(0.4), .clear],
                    startPoint: .bottom,
                    endPoint: .center
                )
                
                if item.wearCount > 0 {
                    Label("\(item.wearCount)", systemImage: "flame.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(6)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                        .padding(8)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.subCategory ?? item.categoryEnum?.displayName ?? "未分类")
                    .font(AppFonts.headline(14))
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(1)
                
                HStack {
                    if let brand = item.brand, !brand.isEmpty {
                        Text(brand).font(AppFonts.caption(11)).foregroundColor(AppColors.textSecondary).lineLimit(1)
                    }
                    
                    Spacer()
                    
                    if item.price > 0 {
                        Text(item.priceText)
                            .font(AppFonts.mono(11))
                            .foregroundColor(AppColors.primary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppColors.primary.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
            }
            .padding(10)
        }
        .background(AppColors.cardBackground)
        .cornerRadius(16)
        .appShadow(.medium)
        .opacity(isVisible ? 1.0 : 0.0)
        .offset(y: isVisible ? 0 : 20)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(index) * 0.05)) {
                isVisible = true
            }
        }
    }
}
