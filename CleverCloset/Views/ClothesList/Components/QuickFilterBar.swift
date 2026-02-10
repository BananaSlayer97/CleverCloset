//
//  QuickFilterBar.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

struct QuickFilterBar: View {
    @ObservedObject var filter: ClothingFilter
    
    var body: some View {
        VStack(spacing: 0) {
            // 第一层：智能筛选 + 大类图标
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    filterButton(title: ClothingFilter.QuickFilterType.all.displayName, icon: "square.grid.2x2", isSelected: !filter.isFiltering) {
                        withAnimation { filter.reset() }
                    }
                    
                    Divider().frame(height: 20)
                    
                    ForEach([ClothingFilter.QuickFilterType.recent, .popular, .highValue, .idle], id: \.self) { type in
                        filterButton(title: type.displayName, icon: type.icon, isSelected: filter.activeQuickFilter == type) {
                            withAnimation { filter.activeQuickFilter = type }
                        }
                    }
                    
                    Divider().frame(height: 20)
                    
                    ForEach(ClothingCategory.allCases, id: \.self) { category in
                        categoryButton(category)
                    }
                }
                .padding(.horizontal, 24).padding(.vertical, 14)
            }
            
            // 第二层：展开的子类
            if let selectedCategory = currentSingleCategory {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        Text("\(selectedCategory.displayName)细分:").font(AppFonts.caption(11)).foregroundColor(.secondary)
                        
                        ForEach(selectedCategory.subCategories, id: \.identifier) { sub in
                            let isSubSelected = filter.selectedSubCategories.contains(sub.rawValue)
                            Button {
                                withAnimation(AppAnimations.quick) {
                                    if isSubSelected { filter.selectedSubCategories.remove(sub.rawValue) }
                                    else { filter.selectedSubCategories.insert(sub.rawValue) }
                                }
                            } label: {
                                Text(sub.displayName).font(AppFonts.caption(12)).padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(isSubSelected ? AppColors.primary.opacity(0.15) : Color.primary.opacity(0.04))
                                    .foregroundColor(isSubSelected ? AppColors.primary : .secondary)
                                    .cornerRadius(8)
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSubSelected ? AppColors.primary : Color.clear, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24).padding(.bottom, 14)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background {
            #if os(macOS)
            VisualEffectView(material: .titlebar, blendingMode: .withinWindow)
            #else
            VisualEffectView(style: .systemUltraThinMaterial)
            #endif
        }
    }
    
    private var currentSingleCategory: ClothingCategory? {
        guard filter.selectedCategories.count == 1, let catId = filter.selectedCategories.first else { return nil }
        return ClothingCategory.from(identifier: catId)
    }
    
    private func filterButton(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(AppFonts.headline(13))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(isSelected ? AppColors.primary : Color.primary.opacity(0.05))
                .foregroundColor(isSelected ? .white : .primary).cornerRadius(10)
        }
        .buttonStyle(.plain).ccHoverEffect()
    }
    
    private func categoryButton(_ category: ClothingCategory) -> some View {
        let isSelected = filter.selectedCategories.contains(category.identifier)
        return Button {
            withAnimation(AppAnimations.liquid) {
                if isSelected { filter.selectedCategories.remove(category.identifier); filter.selectedSubCategories.removeAll() }
                else { filter.selectedCategories = [category.identifier]; filter.selectedSubCategories.removeAll() }
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: categoryIcon(for: category)).font(.system(size: 18)).frame(width: 20, height: 20)
                Text(category.displayName).font(AppFonts.caption(10))
            }
            .frame(width: 50).foregroundColor(isSelected ? AppColors.primary : .secondary).scaleEffect(isSelected ? 1.1 : 1.0)
        }
        .buttonStyle(.plain).ccHoverEffect()
    }
    
    private func categoryIcon(for category: ClothingCategory) -> String {
        switch category {
        case .top: return "tshirt"
        case .bottom: return "hanger"
        case .dress: return "sparkles"
        case .outer: return "cloud.sun.rain"
        case .shoes: return "shoe"
        case .accessory: return "handbag"
        }
    }
}
