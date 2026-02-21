//
//  OutfitTimelineComponents.swift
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

// MARK: - 增强版穿搭记录行
struct EnhancedOutfitRecordRow: View {
    let record: OutfitRecord
    var index: Int = 0
    
    @State private var isHovered = false
    @State private var appeared = false
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 日期标签
            VStack(spacing: 4) {
                Text(dayText).font(AppFonts.title(24)).foregroundStyle(AppColors.gradientPrimary)
                Text(record.weekdayText).font(AppFonts.caption()).foregroundColor(.secondary)
            }.frame(width: 50)
            
            // 时间轴线
            VStack(spacing: 0) {
                Circle().fill(AppColors.gradientPrimary).frame(width: 14, height: 14)
                    .shadow(color: AppColors.primary.opacity(0.3), radius: 4, x: 0, y: 2)
                Rectangle().fill(LinearGradient(colors: [AppColors.primary.opacity(0.5), AppColors.primary.opacity(0.1)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 2)
            }
            
            // 内容卡片
            VStack(alignment: .leading, spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(record.clothingItems, id: \.self) { item in
                            EnhancedSmallThumbnail(item: item)
                        }
                    }
                }
                
                if let note = record.note, !note.isEmpty {
                    Text(note).font(AppFonts.body()).foregroundColor(.secondary).lineLimit(2)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color.secondary.opacity(0.08)).cornerRadius(8)
                }
                
                HStack(spacing: 12) {
                    Label("\(record.clothingItems.count) 件", systemImage: "tshirt")
                    if Calendar.current.isDateInToday(record.date ?? Date.distantPast) {
                        Text("今天").padding(.horizontal, 8).padding(.vertical, 2)
                            .background(AppColors.gradientSecondary).cornerRadius(4).foregroundColor(.white)
                    }
                }.font(AppFonts.caption()).foregroundColor(.secondary)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(isHovered ? Color.primary.opacity(0.03) : .clear).background(.ultraThinMaterial)
            .cornerRadius(16)
            .shadow(color: .black.opacity(isHovered ? 0.08 : 0.03), radius: isHovered ? 12 : 6, x: 0, y: isHovered ? 6 : 3)
        }
        .padding(.horizontal, 24).padding(.vertical, 8)
        .opacity(appeared ? 1 : 0).offset(x: appeared ? 0 : -20)
        .onAppear { withAnimation(AppAnimations.smooth.delay(Double(index) * 0.05)) { appeared = true } }
        .onHover { isHovered = $0 }
    }
    
    private var dayText: String {
        guard let date = record.date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
}

// MARK: - 增强版小缩略图
struct EnhancedSmallThumbnail: View {
    let item: ClothingItem
    @State private var isHovered = false
    
    var body: some View {
        Group {
            if let imagePath = item.imagePath, let image = ImageManager.shared.loadThumbnail(relativePath: imagePath, pointSize: CGSize(width: 60, height: 60)) {
                Image(platformImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "tshirt").foregroundColor(.secondary)
            }
        }
        .frame(width: 56, height: 56).background(Color.secondary.opacity(0.1)).cornerRadius(10).clipped()
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(isHovered ? AppColors.primary : Color.clear, lineWidth: 2))
        .scaleEffect(isHovered ? 1.08 : 1.0)
        .animation(AppAnimations.quick, value: isHovered)
        .onHover { isHovered = $0 }
    }
}
