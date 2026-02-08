//
//  RankingComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

struct EnhancedRankingRow: View {
    let rank: Int
    let item: ClothingItem
    let valueText: String
    let isLast: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // 排名徽章
            Text("\(rank)")
                .font(AppFonts.mono(14))
                .foregroundColor(rankColor)
                .frame(width: 28, height: 28)
                .background(rankColor.opacity(0.15))
                .clipShape(Circle())
            
            // 衣物信息
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name ?? item.subCategory ?? "未命名")
                    .font(AppFonts.body(13))
                    .lineLimit(1)
                
                Text(item.subCategory ?? "-")
                    .font(AppFonts.caption(11))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // 数值
            Text(valueText)
                .font(AppFonts.mono(12))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color.clear)
        .overlay(alignment: .bottom) {
            if !isLast {
                Divider()
                    .padding(.leading, 52)
            }
        }
    }
    
    private var rankColor: Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .blue
        }
    }
}

struct RankingCard<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: () -> Content
    
    init(title: String, icon: String, iconColor: Color = .primary, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                Text(title)
                    .font(AppFonts.headline(16))
                Spacer()
            }
            
            content()
        }
        .padding(20)
        .liquidGlassBackground(radius: 20)
    }
}
