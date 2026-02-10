//
//  SidebarView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct SidebarView: View {
    @Binding var selection: SidebarItem?
    @Namespace private var ns
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // App Logo / Title
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppColors.gradientPrimary)
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: "tshirt.fill")
                        .foregroundColor(.white)
                        .font(AppFonts.headline(16))
                }
                
                Text("CleverCloset")
                    .font(AppFonts.headline(18))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
            
            // Navigation Items
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(SidebarItem.allCases) { item in
                        SidebarRow(item: item, isSelected: selection == item) {
                            withAnimation(AppAnimations.liquid) {
                                selection = item
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
            }
            
            Spacer()
            
            // User info or small footer
            HStack {
                Image(systemName: "person.crop.circle.fill")
                    .font(.title3)
                    .foregroundColor(.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(PlatformUser.fullName)
                        .font(AppFonts.caption(12))
                    
                    Text("Fashion Enthusiast")
                        .font(AppFonts.caption(10))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(16)
            .background(Color.primary.opacity(0.03))
        }
        #if os(macOS)
        .background(VisualEffectView(material: .sidebar, blendingMode: .withinWindow))
        #else
        .background(VisualEffectView(style: .systemThinMaterial))
        #endif
    }
    }


struct SidebarRow: View {
    let item: SidebarItem
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Icon with subtle background
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(AppColors.primary.opacity(0.15))
                            .frame(width: 28, height: 28)
                    }
                    
                    Image(systemName: isSelected ? "\(item.icon).fill" : item.icon)
                        .font(AppFonts.body(14).weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? AppColors.primary : .secondary)
                }
                .frame(width: 28, height: 28)
                
                Text(item.rawValue)
                    .font(AppFonts.body(14))
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundColor(isSelected ? .primary : .secondary)
                
                Spacer()
                
                if isSelected {
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 4, height: 4)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.primary.opacity(0.05))
                } else if isHovered {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.primary.opacity(0.03))
                }
            }
            .ccHoverEffect() // Already includes scale and shadow
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
