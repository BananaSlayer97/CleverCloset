//
//  SidebarView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

// MARK: - Premium Sidebar Design
struct SidebarView: View {
    @Binding var selection: SidebarItem?
    @Namespace private var ns
    
    var body: some View {
        ZStack {
            // Glass Background
            #if os(macOS)
            VisualEffectView(material: .sidebar, blendingMode: .withinWindow)
                .ignoresSafeArea()
            #else
            VisualEffectView(style: .systemUltraThinMaterial)
                .ignoresSafeArea()
            #endif
            
            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(colors: [AppColors.primary, AppColors.accent], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .frame(width: 40, height: 40)
                            .shadow(color: AppColors.primary.opacity(0.3), radius: 8, x: 0, y: 4)
                        
                        Image(systemName: "tshirt.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CLEVER")
                            .font(AppFonts.subheadline(11))
                            .tracking(2)
                            .foregroundColor(.secondary)
                        Text("CLOSET")
                            .font(AppFonts.title(20))
                            .tracking(1)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .padding(.bottom, 32)
                
                // Navigation Items
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        ForEach(SidebarItem.allCases) { item in
                            SidebarRow(item: item, isSelected: selection == item, namespace: ns) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    selection = item
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                
                Spacer()
                
                // User Profile Footer
                HStack(spacing: 12) {
                    Circle()
                        .fill(AppColors.secondary.opacity(0.2))
                        .frame(width: 36, height: 36)
                        .overlay(
                            Image(systemName: "person.fill")
                                .foregroundColor(AppColors.secondary)
                                .font(.system(size: 16))
                        )
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(PlatformUser.fullName)
                            .font(AppFonts.headline(13))
                        Text("Premium Member")
                            .font(AppFonts.caption(10))
                            .foregroundColor(AppColors.primary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .opacity(0.5)
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.05))
                )
                .padding(16)
            }
        }
    }
}

struct SidebarRow: View {
    let item: SidebarItem
    let isSelected: Bool
    var namespace: Namespace.ID
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.primary.opacity(0.1))
                        .matchedGeometryEffect(id: "bg", in: namespace)
                }
                
                if isHovered && !isSelected {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.primary.opacity(0.03))
                }
                
                HStack(spacing: 16) {
                    Image(systemName: isSelected ? "\(item.icon).fill" : item.icon)
                        .font(.system(size: 18, weight: isSelected ? .semibold : .medium))
                        .foregroundColor(isSelected ? AppColors.primary : .secondary)
                        .frame(width: 24)
                        .symbolEffect(.bounce, value: isSelected)
                    
                    Text(item.rawValue)
                        .font(isSelected ? AppFonts.headline(15) : AppFonts.body(15))
                        .foregroundColor(isSelected ? .primary : .secondary)
                    
                    Spacer()
                    
                    if isSelected {
                        Capsule()
                            .fill(AppColors.primary)
                            .frame(width: 3, height: 16)
                            .matchedGeometryEffect(id: "indicator", in: namespace)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
