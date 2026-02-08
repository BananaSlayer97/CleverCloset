//
//  Localization.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI

// MARK: - 本地化字符串键

/// 应用本地化字符串键枚举
/// 提供类型安全的本地化字符串访问
enum L10n {
    
    // MARK: - 通用
    
    enum General {
        static let appName = "app_name".localized
        static let cancel = "cancel".localized
        static let confirm = "confirm".localized
        static let save = "save".localized
        static let delete = "delete".localized
        static let edit = "edit".localized
        static let done = "done".localized
        static let add = "add".localized
        static let close = "close".localized
        static let search = "search".localized
        static let loading = "loading".localized
        static let error = "error".localized
        static let success = "success".localized
        static let warning = "warning".localized
    }
    
    // MARK: - 侧边栏
    
    enum Sidebar {
        static let closet = "sidebar_closet".localized
        static let dashboard = "sidebar_dashboard".localized
        static let recommendation = "sidebar_recommendation".localized
        static let timeline = "sidebar_timeline".localized
        static let profile = "sidebar_profile".localized
    }
    
    // MARK: - 衣橱
    
    enum Closet {
        static let emptyTitle = "closet_empty_title".localized
        static let emptyDescription = "closet_empty_description".localized
        static let addClothing = "closet_add_clothing".localized
        static let searchPlaceholder = "closet_search_placeholder".localized
    }
    
    // MARK: - 快速筛选
    
    enum Filter {
        static let all = "filter_all".localized
        static let recent = "filter_recent".localized
        static let highValue = "filter_high_value".localized
        static let popular = "filter_popular".localized
        static let waterproof = "filter_waterproof".localized
    }
    
    // MARK: - 仪表盘
    
    enum Dashboard {
        static let title = "dashboard_title".localized
        static let greetingMorning = "dashboard_greeting_morning".localized
        static let greetingAfternoon = "dashboard_greeting_afternoon".localized
        static let greetingEvening = "dashboard_greeting_evening".localized
        static let welcome = "dashboard_welcome".localized
        static let totalItems = "dashboard_total_items".localized
        static let totalWears = "dashboard_total_wears".localized
        static let closetValue = "dashboard_closet_value".localized
        static let avgCpv = "dashboard_avg_cpv".localized
        static let idleItems = "dashboard_idle_items".localized
        static let avgWear = "dashboard_avg_wear".localized
        static let mostWorn = "dashboard_most_worn".localized
        static let leastWorn = "dashboard_least_worn".localized
        
        static func milestone(_ count: Int) -> String {
            String(format: "dashboard_milestone".localized, count)
        }
    }
    
    // MARK: - 推荐
    
    enum Recommendation {
        static let title = "recommendation_title".localized
        static let today = "recommendation_today".localized
        static let refresh = "recommendation_refresh".localized
        static let wearThis = "recommendation_wear_this".localized
        static let emptyTitle = "recommendation_empty_title".localized
        static let emptyDescription = "recommendation_empty_description".localized
        static let confirmTitle = "recommendation_confirm_title".localized
        static let saved = "recommendation_saved".localized
    }
    
    // MARK: - 添加衣物
    
    enum AddClothing {
        static let title = "add_clothing_title".localized
        static let selectImage = "add_clothing_select_image".localized
        static let dropHint = "add_clothing_drop_hint".localized
        static let aiRecognize = "add_clothing_ai_recognize".localized
        static let recognizing = "add_clothing_recognizing".localized
        static let category = "add_clothing_category".localized
        static let subcategory = "add_clothing_subcategory".localized
        static let brand = "add_clothing_brand".localized
        static let price = "add_clothing_price".localized
        static let materials = "add_clothing_materials".localized
        static let colors = "add_clothing_colors".localized
        static let seasons = "add_clothing_seasons".localized
        static let notes = "add_clothing_notes".localized
        static let success = "add_clothing_success".localized
    }
    
    // MARK: - 详情
    
    enum Detail {
        static let basicInfo = "detail_basic_info".localized
        static let usageStats = "detail_usage_stats".localized
        static let serviceRecord = "detail_service_record".localized
        static let wearCount = "detail_wear_count".localized
        static let lastWorn = "detail_last_worn".localized
        static let createdAt = "detail_created_at".localized
        static let cpv = "detail_cpv".localized
        static let neverWorn = "detail_never_worn".localized
        static let recordWear = "detail_record_wear".localized
        static let copyInfo = "detail_copy_info".localized
    }
    
    // MARK: - 时间轴
    
    enum Timeline {
        static let title = "timeline_title".localized
        static let addRecord = "timeline_add_record".localized
        static let emptyTitle = "timeline_empty_title".localized
        static let emptyDescription = "timeline_empty_description".localized
        
        static func itemsCount(_ count: Int) -> String {
            String(format: "timeline_items_count".localized, count)
        }
    }
    
    // MARK: - 设置
    
    enum Settings {
        static let title = "settings_title".localized
        static let apiKeys = "settings_api_keys".localized
        static let weatherApi = "settings_weather_api".localized
        static let openaiApi = "settings_openai_api".localized
        static let backup = "settings_backup".localized
        static let about = "settings_about".localized
    }
    
    // MARK: - 错误
    
    enum Error {
        static let saveFailed = "error_save_failed".localized
        static let loadFailed = "error_load_failed".localized
        static let network = "error_network".localized
        static let aiService = "error_ai_service".localized
        static let tryAgain = "error_try_again".localized
    }
    
    // MARK: - Toast
    
    enum Toast {
        static let itemRemoved = "toast_item_removed".localized
        static let wearRecorded = "toast_wear_recorded".localized
        static let copied = "toast_copied".localized
    }
}

// MARK: - String 扩展

extension String {
    /// 获取本地化字符串
    var localized: String {
        NSLocalizedString(self, comment: "")
    }
    
    /// 带参数的本地化字符串
    func localized(with arguments: CVarArg...) -> String {
        String(format: self.localized, arguments: arguments)
    }
}
