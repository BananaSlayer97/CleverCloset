//
//  ClothingFilter.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import Combine
import SwiftUI
import SwiftData

class ClothingFilter: ObservableObject {
    @Published var searchText: String = ""
    @Published var selectedCategories: Set<String> = []
    @Published var selectedSeasons: Set<String> = []
    @Published var selectedColors: Set<String> = []
    @Published var selectedSubCategories: Set<String> = [] // ✨ 新增子类筛选
    @Published var sortOption: SortOption = .dateDesc
    @Published var activeQuickFilter: QuickFilterType = .all

    enum SortOption: String, CaseIterable, Identifiable {
        case dateDesc = "date_desc"
        case dateAsc = "date_asc"
        case wearCountDesc = "wear_count_desc"
        case priceDesc = "price_desc"
        case priceAsc = "price_asc"

        var id: String { rawValue }
        
        var displayName: String {
            switch self {
            case .dateDesc: return "sort_date_desc".localized
            case .dateAsc: return "sort_date_asc".localized
            case .wearCountDesc: return "sort_wear_count_desc".localized
            case .priceDesc: return "sort_price_desc".localized
            case .priceAsc: return "sort_price_asc".localized
            }
        }
    }

    enum QuickFilterType: String, CaseIterable, Identifiable {
        case all = "all"
        case recent = "recent"
        case highValue = "highValue"
        case popular = "popular"
        case waterproof = "waterproof"
        case idle = "idle"
        
        var id: String { rawValue }
        
        var displayName: String {
            switch self {
            case .all: return "filter_all".localized
            case .recent: return "filter_recent".localized
            case .highValue: return "filter_high_value".localized
            case .popular: return "filter_popular".localized
            case .waterproof: return "filter_waterproof".localized
            case .idle: return "filter_idle".localized
            }
        }
        
        var icon: String {
            switch self {
            case .all: return "square.grid.2x2"
            case .recent: return "sparkles"
            case .highValue: return "crown.fill"
            case .popular: return "flame.fill"
            case .waterproof: return "cloud.rain.fill"
            case .idle: return "clock.badge.exclamationmark"
            }
        }
    }

    var isFiltering: Bool {
        activeQuickFilter != .all || !searchText.isEmpty || !selectedCategories.isEmpty || !selectedSeasons.isEmpty || !selectedColors.isEmpty
    }
    
    func reset() {
        searchText = ""
        selectedCategories = []
        selectedSeasons = []
        selectedColors = []
        selectedSubCategories = [] // ✨ 重置子类
        sortOption = .dateDesc
        activeQuickFilter = .all
    }
    
    /// 应用从自然语言解析出的语义化筛选
    func applySemanticFilter(_ result: SemanticFilterResult) {
        withAnimation {
            if !result.searchText.isEmpty {
                searchText = result.searchText
            }
            if let cat = result.category {
                selectedCategories = [cat.identifier]
            }
            if !result.seasons.isEmpty {
                selectedSeasons = Set(result.seasons.map { $0.identifier })
            }
            if !result.colors.isEmpty {
                selectedColors = Set(result.colors.map { $0.identifier })
            }
            // 注意：isIdle 这里我们可以通过 activeQuickFilter 扩展或者直接影响谓词
            // 为了简单，我们如果 detect 到 isIdle，可以切换到一个特定的 QuickFilter (如果存在)
            // 或者直接在这里支持 isIdle 状态。因为 ClothingFilter 之前没支持 isIdle，我们加一个属性。
        }
    }
    
    // 生成 Core Data 查询谓词
    var predicate: NSPredicate? {
        var predicates: [NSPredicate] = []
        
        // 1. 快捷过滤逻辑
        switch activeQuickFilter {
        case .recent:
            let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            predicates.append(NSPredicate(format: "createdAt >= %@", sevenDaysAgo as NSDate))
        case .highValue:
            predicates.append(NSPredicate(format: "price >= 500"))
        case .popular:
            predicates.append(NSPredicate(format: "wearCount >= 5"))
        case .waterproof:
            // 匹配防水材质或外套类别（使用参数化查询）
            let waterproofPredicate = NSPredicate(format: "materialsData CONTAINS[cd] %@ OR materialsData CONTAINS[cd] %@ OR category == %@", "防水", "waterproof", "outer")
            predicates.append(waterproofPredicate)
        case .idle:
            // ✨ 闲置衣物：90天未穿或从未穿过
            let ninetyDaysAgo = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
            predicates.append(NSPredicate(format: "lastWornAt < %@ OR lastWornAt == nil", ninetyDaysAgo as NSDate))
        case .all:
            break
        }
        
        // 2. 搜索关键词
        if !searchText.isEmpty {
            let searchPredicate = NSPredicate(format: "subCategory CONTAINS[cd] %@ OR brand CONTAINS[cd] %@", searchText, searchText)
            predicates.append(searchPredicate)
        }
        
        // 3. 详细维度筛选
        if !selectedCategories.isEmpty {
            predicates.append(NSPredicate(format: "category IN %@", selectedCategories))
        }
        
        if !selectedSeasons.isEmpty {
            let seasonPredicates = selectedSeasons.map { NSPredicate(format: "seasonData CONTAINS %@", $0) }
            predicates.append(NSCompoundPredicate(orPredicateWithSubpredicates: seasonPredicates))
        }
        
        if !selectedColors.isEmpty {
            let colorPredicates = selectedColors.map { NSPredicate(format: "colorsData CONTAINS %@", $0) }
            predicates.append(NSCompoundPredicate(orPredicateWithSubpredicates: colorPredicates))
        }

        if !selectedSubCategories.isEmpty {
            predicates.append(NSPredicate(format: "subCategory IN %@", selectedSubCategories))
        }
        
        if predicates.isEmpty {
            return nil
        }
        
        return NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
    }
    
    // 生成 SwiftData 排序描述符
    var swiftDataSortDescriptors: [SortDescriptor<ClothingItem>] {
        switch sortOption {
        case .dateDesc:
            return [SortDescriptor(\.createdAt, order: .reverse)]
        case .dateAsc:
            return [SortDescriptor(\.createdAt, order: .forward)]
        case .wearCountDesc:
            return [SortDescriptor(\.wearCount, order: .reverse)]
        case .priceDesc:
            return [SortDescriptor(\.price, order: .reverse)]
        case .priceAsc:
            return [SortDescriptor(\.price, order: .forward)]
        }
    }
    
    // 在内存中执行过滤，避开 iOS 17 #Predicate 的编译复杂度限制
    func applyFilter(to items: [ClothingItem]) -> [ClothingItem] {
        let search = searchText.lowercased()
        let hasSearch = !search.isEmpty
        let isHighValue = activeQuickFilter == .highValue
        let isPopular = activeQuickFilter == .popular
        let isIdle = activeQuickFilter == .idle
        
        let idleDate = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        
        return items.filter { item in
            if hasSearch {
                let matchBrand = item.brand?.lowercased().contains(search) == true
                let matchSub = item.subCategory?.lowercased().contains(search) == true
                if !matchBrand && !matchSub { return false }
            }
            if !selectedCategories.isEmpty && !selectedCategories.contains(item.category ?? "") { return false }
            if !selectedSubCategories.isEmpty && !selectedSubCategories.contains(item.subCategory ?? "") { return false }
            if !selectedSeasons.isEmpty && selectedSeasons.isDisjoint(with: Set(item.season)) { return false }
            if !selectedColors.isEmpty && selectedColors.isDisjoint(with: Set(item.colors)) { return false }
            
            if isHighValue && item.price < 500 { return false }
            if isPopular && item.wearCount < 5 { return false }
            if isIdle {
                if let lastWorn = item.lastWornAt, lastWorn >= idleDate { return false }
            }
            
            return true
        }
    }
}
