//
//  ClothingFilter.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation
import SwiftUI
import Combine

class ClothingFilter: ObservableObject {
    @Published var searchText: String = ""
    @Published var selectedCategories: Set<String> = []
    @Published var selectedSeasons: Set<String> = []
    @Published var selectedColors: Set<String> = []
    @Published var sortOption: SortOption = .dateDesc
    @Published var activeQuickFilter: QuickFilterType = .all

    enum SortOption: String, CaseIterable, Identifiable {
        case dateDesc = "最新添加"
        case dateAsc = "最早添加"
        case wearCountDesc = "穿得最多"
        case priceDesc = "价格最高"
        case priceAsc = "价格最低"

        var id: String { rawValue }
    }

    enum QuickFilterType: String, CaseIterable, Identifiable {
        case all = "全部"
        case recent = "最近添加"
        case highValue = "高价值"
        case popular = "常穿"
        case waterproof = "雨天优选"
        
        var id: String { rawValue }
        
        var icon: String {
            switch self {
            case .all: return "square.grid.2x2"
            case .recent: return "sparkles"
            case .highValue: return "crown.fill"
            case .popular: return "flame.fill"
            case .waterproof: return "cloud.rain.fill"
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
        sortOption = .dateDesc
        activeQuickFilter = .all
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
            // 简单匹配：材质包含防水或类别是外套
            predicates.append(NSPredicate(format: "materials CONTAINS[cd] '防水' OR materials CONTAINS[cd] 'waterproof' OR category == '外套' OR category == 'Outerwear'"))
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
            let seasonPredicates = selectedSeasons.map { NSPredicate(format: "season CONTAINS %@", $0) }
            predicates.append(NSCompoundPredicate(orPredicateWithSubpredicates: seasonPredicates))
        }
        
        if !selectedColors.isEmpty {
            let colorPredicates = selectedColors.map { NSPredicate(format: "colors CONTAINS %@", $0) }
            predicates.append(NSCompoundPredicate(orPredicateWithSubpredicates: colorPredicates))
        }
        
        if predicates.isEmpty {
            return nil
        }
        
        return NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
    }
    
    // 生成排序描述符
    var sortDescriptors: [NSSortDescriptor] {
        switch sortOption {
        case .dateDesc:
            return [NSSortDescriptor(keyPath: \ClothingItem.createdAt, ascending: false)]
        case .dateAsc:
            return [NSSortDescriptor(keyPath: \ClothingItem.createdAt, ascending: true)]
        case .wearCountDesc:
            return [NSSortDescriptor(keyPath: \ClothingItem.wearCount, ascending: false)]
        case .priceDesc:
            return [NSSortDescriptor(keyPath: \ClothingItem.price, ascending: false)]
        case .priceAsc:
            return [NSSortDescriptor(keyPath: \ClothingItem.price, ascending: true)]
        }
    }
}
