//
//  TagButtons.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - 颜色标签按钮
struct ColorTagButton: View {
    let color: ClothingColor
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(ColorMapping.color(for: color.identifier))
                    .frame(width: 14, height: 14)
                    .overlay(
                        Circle()
                            .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                    )
                
                Text(color.displayName)
                    .font(AppFonts.caption())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? ColorMapping.color(for: color.identifier).opacity(0.2) : Color.secondary.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? ColorMapping.color(for: color.identifier) : Color.clear, lineWidth: 2)
            )
            .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(AppAnimations.quick, value: isHovered)
        .animation(AppAnimations.quick, value: isSelected)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - 季节标签按钮
struct SeasonTagButton: View {
    let season: Season
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    private var seasonColor: Color {
        switch season {
        case .spring: return Color(hex: "8BC34A")
        case .summer: return Color(hex: "FF9800")
        case .autumn: return Color(hex: "795548")
        case .winter: return Color(hex: "03A9F4")
        }
    }
    
    private var seasonIcon: String {
        switch season {
        case .spring: return "leaf"
        case .summer: return "sun.max"
        case .autumn: return "wind"
        case .winter: return "snowflake"
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: seasonIcon)
                    .font(.system(size: 11))
                    .foregroundColor(isSelected ? seasonColor : .secondary)
                
                Text(season.displayName)
                    .font(AppFonts.caption())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? seasonColor.opacity(0.15) : Color.secondary.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? seasonColor : Color.clear, lineWidth: 2)
            )
            .foregroundColor(isSelected ? seasonColor : .secondary)
            .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(AppAnimations.quick, value: isHovered)
        .animation(AppAnimations.quick, value: isSelected)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - 材质标签按钮
struct MaterialTagButton: View {
    let material: ClothingMaterial
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            Text(material.displayName)
                .font(AppFonts.caption())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? AppColors.primary.opacity(0.15) : Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? AppColors.primary : Color.clear, lineWidth: 2)
                )
                .foregroundColor(isSelected ? AppColors.primary : .secondary)
                .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(AppAnimations.quick, value: isHovered)
        .animation(AppAnimations.quick, value: isSelected)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
