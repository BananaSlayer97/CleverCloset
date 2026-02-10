//
//  FilterSheetView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct FilterSheetView: View {
    @ObservedObject var filter: ClothingFilter
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                // 排序
                Section(L10n.Filter.sectionSort) {
                    Picker(L10n.Filter.sectionSort, selection: $filter.sortOption) {
                        ForEach(ClothingFilter.SortOption.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                // 类别
                Section(L10n.Filter.sectionCategory) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(ClothingCategory.allCases, id: \.identifier) { category in
                            FilterTag(
                                title: category.displayName,
                                isSelected: filter.selectedCategories.contains(category.identifier)
                            ) {
                                toggleSelection(&filter.selectedCategories, item: category.identifier)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // 季节
                Section(L10n.Filter.sectionSeason) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(Season.allCases, id: \.identifier) { season in
                            FilterTag(
                                title: season.displayName,
                                isSelected: filter.selectedSeasons.contains(season.identifier)
                            ) {
                                toggleSelection(&filter.selectedSeasons, item: season.identifier)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // 颜色
                Section(L10n.Filter.sectionColor) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(ClothingColor.allCases, id: \.identifier) { color in
                            FilterColorTag(
                                color: color,
                                isSelected: filter.selectedColors.contains(color.identifier)
                            ) {
                                toggleSelection(&filter.selectedColors, item: color.identifier)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // 重置
                Section {
                    Button(role: .destructive) {
                        withAnimation {
                            filter.reset()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Text(L10n.Filter.reset)
                            Spacer()
                        }
                    }
                    .disabled(!filter.isFiltering && filter.sortOption == .dateDesc)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(L10n.Filter.title)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.Filter.done) {
                        dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 600)
    }
    
    private func toggleSelection(_ set: inout Set<String>, item: String) {
        if set.contains(item) {
            set.remove(item)
        } else {
            set.insert(item)
        }
    }
}

struct FilterTag: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(isSelected ? AppColors.primary.opacity(0.15) : Color.secondary.opacity(0.1))
                .foregroundColor(isSelected ? AppColors.primary : .secondary)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? AppColors.primary : Color.clear, lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
    }
}

struct FilterColorTag: View {
    let color: ClothingColor
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(ColorMapping.color(for: color.identifier))
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color.primary.opacity(0.1), lineWidth: 1))
                
                Text(color.displayName)
            }
            .font(.caption)
            .fontWeight(isSelected ? .semibold : .regular)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(isSelected ? ColorMapping.color(for: color.identifier).opacity(0.15) : Color.secondary.opacity(0.1))
            .foregroundColor(.primary)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? ColorMapping.color(for: color.identifier) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}
