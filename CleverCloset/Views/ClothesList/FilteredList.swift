//
//  FilteredList.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import CoreData

struct FilteredList: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var filter: ClothingFilter
    @Binding var selection: ClothingItem?
    var animation: Namespace.ID
    @Binding var viewMode: ClothesListView.ViewMode
    var onAdd: () -> Void
    
    @FetchRequest private var clothItems: FetchedResults<ClothingItem>
    @State private var weatherCondition: WeatherInfo.WeatherCondition?
    
    init(filter: ClothingFilter, selection: Binding<ClothingItem?>, animation: Namespace.ID, viewMode: Binding<ClothesListView.ViewMode>, onAdd: @escaping () -> Void) {
        self.filter = filter
        self._selection = selection
        self.animation = animation
        self._viewMode = viewMode
        self.onAdd = onAdd
        
        _clothItems = FetchRequest<ClothingItem>(
            sortDescriptors: filter.sortDescriptors,
            predicate: filter.predicate,
            animation: .default
        )
    }
    
    var body: some View {
        VStack(spacing: 0) {
            QuickFilterBar(filter: filter).divider()
            
            Group {
                if clothItems.isEmpty {
                    emptyStateView
                } else {
                    contentView
                }
            }
        }
        .task {
            weatherCondition = try? await OutfitRecommendationService.shared.getCurrentWeather().condition
        }
    }
    
    @ViewBuilder
    private var emptyStateView: some View {
        if filter.isFiltering {
            ContentUnavailableView.search(text: filter.searchText)
        } else {
            EmptyStateView(
                icon: weatherCondition != nil ? "cloud.sun.fill" : "tshirt.fill",
                title: emptyStateTitle,
                description: emptyStateDescription,
                actionTitle: "添加第一件衣服",
                action: { 
                    HapticManager.shared.medium()
                    onAdd()
                }
            )
        }
    }
    
    @ViewBuilder
    private var contentView: some View {
        if filter.isFiltering {
            filterStatsHeader
        }
        
        if viewMode == .list {
            listView
        } else {
            gridView
        }
    }
    
    private var filterStatsHeader: some View {
        HStack {
            Text("找到 \(clothItems.count) 件符合条件的衣物").font(AppFonts.caption(11)).foregroundColor(.secondary)
            Spacer()
            Button("清除筛选") { 
                HapticManager.shared.light()
                withAnimation { filter.reset() } 
            }
            .buttonStyle(.plain).font(AppFonts.caption(11)).foregroundColor(AppColors.primary)
        }
        .padding(.horizontal, 24).padding(.vertical, 8)
    }
    
    private var listView: some View {
        List(selection: $selection) {
            ForEach(groupedItems, id: \.category.identifier) { group in
                Section {
                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                        EnhancedClothingRow(item: item, animation: animation, index: index)
                            .contentShape(Rectangle())
                            .onTapGesture { 
                                HapticManager.shared.selection()
                                withAnimation(.spring()) { selection = item } 
                            }
                            .listRowBackground(selection == item ? AppColors.primary.opacity(0.1) : Color.clear)
                    }
                } header: {
                    HStack {
                        Text(group.category.displayName).font(AppFonts.headline(16))
                        Spacer()
                        Text("\(group.items.count)件").font(AppFonts.caption(12)).foregroundColor(.secondary)
                    }
                }
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .background(Color.clear)
    }
    
    private var gridView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 144, maximum: 200), spacing: 12)], spacing: 12) {
                ForEach(Array(clothItems.enumerated()), id: \.element.id) { index, item in
                    GridClothingCard(item: item, animation: animation)
                        .onTapGesture { 
                            HapticManager.shared.selection()
                            withAnimation(.spring()) { selection = item } 
                        }
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(selection == item ? AppColors.primary : Color.clear, lineWidth: 2))
                }
            }
            .padding(12)
        }
    }
    
    private var groupedItems: [(category: ClothingCategory, items: [ClothingItem])] {
        let grouped = Dictionary(grouping: clothItems) { $0.categoryEnum ?? .accessory }
        let order: [ClothingCategory] = [.top, .bottom, .dress, .outer, .shoes, .accessory]
        return order.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return (category, Array(items))
        }
    }
    
    private var emptyStateTitle: String {
        guard let condition = weatherCondition else { return "衣橱还是空的" }
        switch condition {
        case .sunny: return "今天阳光明媚 ☀️"
        case .rainy: return "外面正在下雨 🌧️"
        case .cloudy: return "今天是阴天 ☁️"
        case .snowy: return "外面下雪了 ❄️"
        case .windy: return "今天风很大 💨"
        }
    }
    
    private var emptyStateDescription: String {
        guard let condition = weatherCondition else { return "添加衣服,开始管理你的衣橱" }
        switch condition {
        case .sunny: return "正是展示新搭的好时机，快来添加你的第一件单品吧！"
        case .rainy: return "下雨天也要心情美美，添加一些防水透气的单品吧。"
        default: return "添加你的心爱单品，让 CleverCloset 为你分担忧愁。"
        }
    }
}
