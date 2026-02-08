//
//  StatCards.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - 渐变统计卡片
struct GradientStatCard: View {
    let title: String
    let value: String
    let icon: String
    let gradient: LinearGradient
    
    @State private var isHovered = false
    @State private var appeared = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            Text(value)
                .font(AppFonts.title(32))
                .foregroundColor(.white)
                .contentTransition(.numericText())
            
            Text(title)
                .font(AppFonts.caption())
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 140)
        .background(gradient)
        .cornerRadius(20)
        .shadow(color: .black.opacity(isHovered ? 0.2 : 0.1), radius: isHovered ? 16 : 8, x: 0, y: isHovered ? 8 : 4)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .scaleEffect(appeared ? 1.0 : 0.9)
        .opacity(appeared ? 1.0 : 0.0)
        .animation(AppAnimations.spring, value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear {
            withAnimation(AppAnimations.bouncy.delay(0.1)) {
                appeared = true
            }
        }
    }
}

// MARK: - 排行榜卡片
struct RankingCard<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: Content
    
    @State private var appeared = false
    
    init(title: String, icon: String, iconColor: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(iconColor)
                Text(title)
                    .font(AppFonts.headline())
            }
            
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
        .opacity(appeared ? 1.0 : 0.0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(AppAnimations.smooth.delay(0.2)) {
                appeared = true
            }
        }
    }
}
