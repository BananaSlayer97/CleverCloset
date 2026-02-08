//
//  Accessibility.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI

// MARK: - 无障碍标识符

/// 无障碍标识符枚举
/// 用于 VoiceOver 和 UI 测试
enum AccessibilityID {
    
    // MARK: - 侧边栏
    
    enum Sidebar {
        static let closetButton = "sidebar_closet_button"
        static let dashboardButton = "sidebar_dashboard_button"
        static let recommendationButton = "sidebar_recommendation_button"
        static let timelineButton = "sidebar_timeline_button"
        static let profileButton = "sidebar_profile_button"
        static let addButton = "sidebar_add_button"
    }
    
    // MARK: - 衣橱
    
    enum Closet {
        static let searchField = "closet_search_field"
        static let filterButton = "closet_filter_button"
        static let sortButton = "closet_sort_button"
        static let clothingList = "closet_clothing_list"
        static func clothingItem(_ id: String) -> String {
            "closet_item_\(id)"
        }
    }
    
    // MARK: - 快速筛选
    
    enum QuickFilter {
        static let allButton = "filter_all_button"
        static let recentButton = "filter_recent_button"
        static let highValueButton = "filter_high_value_button"
        static let popularButton = "filter_popular_button"
        static let waterproofButton = "filter_waterproof_button"
    }
    
    // MARK: - 详情
    
    enum Detail {
        static let image = "detail_clothing_image"
        static let categoryLabel = "detail_category_label"
        static let brandLabel = "detail_brand_label"
        static let priceLabel = "detail_price_label"
        static let wearCountLabel = "detail_wear_count_label"
        static let recordWearButton = "detail_record_wear_button"
        static let deleteButton = "detail_delete_button"
    }
    
    // MARK: - 仪表盘
    
    enum Dashboard {
        static let totalItemsCard = "dashboard_total_items_card"
        static let totalWearsCard = "dashboard_total_wears_card"
        static let closetValueCard = "dashboard_closet_value_card"
        static let avgCpvCard = "dashboard_avg_cpv_card"
    }
    
    // MARK: - 推荐
    
    enum Recommendation {
        static let refreshButton = "recommendation_refresh_button"
        static func outfitCard(_ index: Int) -> String {
            "recommendation_outfit_\(index)"
        }
        static func wearButton(_ index: Int) -> String {
            "recommendation_wear_\(index)"
        }
    }
}

// MARK: - View 扩展

extension View {
    /// 添加无障碍标签和提示
    func accessibilityElement(
        label: String,
        hint: String? = nil,
        value: String? = nil,
        traits: AccessibilityTraits = []
    ) -> some View {
        self
            .accessibilityLabel(label)
            .accessibilityHint(hint ?? "")
            .accessibilityValue(value ?? "")
            .accessibilityAddTraits(traits)
    }
    
    /// 为可点击元素添加无障碍支持
    func accessibleButton(label: String, hint: String? = nil) -> some View {
        self
            .accessibilityLabel(label)
            .accessibilityHint(hint ?? "")
            .accessibilityAddTraits(.isButton)
    }
    
    /// 为图片添加无障碍支持
    func accessibleImage(label: String) -> some View {
        self
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isImage)
    }
    
    /// 为标题添加无障碍支持
    func accessibleHeader(_ label: String) -> some View {
        self
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isHeader)
    }
    
    /// 标记为装饰性元素（VoiceOver 跳过）
    func accessibilityDecorative() -> some View {
        self.accessibilityHidden(true)
    }
}

// MARK: - 衣物描述生成

extension ClothingItem {
    /// 生成 VoiceOver 朗读的完整描述
    var accessibilityDescription: String {
        var parts: [String] = []
        
        // 类别
        if let category = categoryEnum {
            parts.append(category.rawValue)
        }
        
        // 子类别
        if let subCategory = subCategory, !subCategory.isEmpty {
            parts.append(subCategory)
        }
        
        // 品牌
        if let brand = brand, !brand.isEmpty {
            parts.append("品牌 \(brand)")
        }
        
        // 穿着次数
        parts.append("穿着 \(wearCount) 次")
        
        // 价格
        if price > 0 {
            parts.append("价格 \(Int(price)) 元")
        }
        
        return parts.joined(separator: "，")
    }
}

// MARK: - 统计卡片描述

extension GradientStatCard {
    /// 生成统计卡片的无障碍描述
    static func accessibilityLabel(title: String, value: String) -> String {
        "\(title)：\(value)"
    }
}
