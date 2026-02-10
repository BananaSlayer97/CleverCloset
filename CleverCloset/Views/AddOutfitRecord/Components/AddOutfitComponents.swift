//
//  AddOutfitComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - 衣物选择行
struct ClothingSelectionRow: View {
    let item: ClothingItem
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // 缩略图
                ClothingThumbnailView(item: item)
                
                // 信息
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.categoryEnum?.rawValue ?? "未分类").font(.subheadline)
                    if let subCategory = item.subCategory {
                        Text(subCategory).font(.caption).foregroundColor(.secondary)
                    }
                }
                Spacer()
                // 选中标记
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? AppColors.primary : .secondary).font(.title2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 已选择衣物单元格
struct SelectedItemCell: View {
    let item: ClothingItem
    let onRemove: () -> Void
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                if let imagePath = item.imagePath, let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(platformImage: image).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: 70, height: 70).cornerRadius(8).clipped()
                } else {
                    Image(systemName: "tshirt").font(.title).frame(width: 70, height: 70)
                        .background(Color.secondary.opacity(0.1)).cornerRadius(8)
                }
                
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill").symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .red).font(.system(size: 16))
                        .background(Circle().fill(.red).frame(width: 14, height: 14))
                }
                .buttonStyle(.plain).offset(x: 5, y: -5)
            }
            Text(item.categoryEnum?.rawValue ?? "").font(.caption2).lineLimit(1)
        }
    }
}
