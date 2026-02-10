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
        static let times = "general_times".localized
        static let unknownDate = "general_unknown_date".localized
        
        static func daysCount(_ count: Int) -> String {
            String(format: "general_days_count".localized, count)
        }
    }
    
    // MARK: - 侧边栏
    
    enum Sidebar {
        static let closet = "sidebar_closet".localized
        static let dashboard = "sidebar_dashboard".localized
        static let recommendation = "sidebar_recommendation".localized
        static let timeline = "sidebar_timeline".localized
        static let settings = "sidebar_settings".localized
        static let profile = "sidebar_profile".localized
        
        static let selectCategory = "sidebar_select_category".localized
    }
    
    // MARK: - 衣橱
    
    enum Closet {
        static let title = "closet_title".localized
        static let emptyTitle = "closet_empty_title".localized
        static let emptyDescription = "closet_empty_description".localized
        static let addClothing = "closet_add_clothing".localized
        static let batchImport = "closet_batch_import".localized
        static let searchPlaceholder = "closet_search_placeholder".localized
        static let listMode = "closet_list_mode".localized
        static let gridMode = "closet_grid_mode".localized
        static let showAsGrid = "closet_show_as_grid".localized
        static let showAsList = "closet_show_as_list".localized
        static let releaseToImport = "closet_release_to_import".localized
        static let previewCenter = "closet_preview_center".localized
        static let previewDescription = "closet_preview_description".localized
    }
    
    // MARK: - 仪表盘
    
    enum Dashboard {
        static let title = "sidebar_dashboard".localized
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
        
        static let predictiveTips = "dashboard_predictive_tips".localized
        static let styleDNAFull = "dashboard_style_dna_full".localized
        static let styleAchievement = "dashboard_style_achievement".localized
        static let colorStyle = "dashboard_color_style".localized
        static let colorAnalysis = "dashboard_color_analysis".localized
        static let highCPV = "dashboard_high_cpv".localized
        static let dataReport = "dashboard_data_report".localized
        static let exportReport = "dashboard_export_report".localized
        
        static func milestone(_ count: Int) -> String {
            String(format: "dashboard_milestone".localized, count)
        }
    }
    
    // MARK: - 推荐
    
    enum Recommendation {
        static let title = "sidebar_recommendation".localized
        static let today = "recommendation_today".localized
        static let refresh = "recommendation_refresh".localized
        static let wearThis = "recommendation_wear_this".localized
        static let emptyTitle = "recommendation_empty_title".localized
        static let emptyDescription = "recommendation_empty_description".localized
        static let confirmTitle = "recommendation_confirm_title".localized
        static let saved = "recommendation_saved".localized
        
        static let analyzing = "recommendation_analyzing".localized
        static let locationNotice = "recommendation_location_notice".localized
    }

    // MARK: - 风格护照
    
    enum StylePassport {
        static let title = "style_passport_title".localized
        static let titleEn = "style_passport_title_en".localized
        static let verified = "style_passport_verified".localized
        static let name = "style_passport_name".localized
        static let issuedBy = "style_passport_issued_by".localized
        static let primaryStyle = "style_passport_primary_style".localized
        static let dnaSummary = "style_passport_dna_summary".localized
        static let signatureItems = "style_passport_signature_items".localized
        static let footer = "style_passport_footer".localized
        static let share = "style_passport_share".localized
    }
    
    // MARK: - 风格分析
    
    enum Style {
        enum Dimension {
            static let minimalist = "style_dim_minimalist".localized
            static let professional = "style_dim_professional".localized
            static let casual = "style_dim_casual".localized
            static let sporty = "style_dim_sporty".localized
            static let elegant = "style_dim_elegant".localized
        }
        
        static let explorationDescription = "style_exploration_description".localized
        static func summaryMixed(_ label1: String, _ label2: String) -> String {
            String(format: "style_summary_mixed".localized, label1, label2)
        }
        static func summarySingle(_ label: String) -> String {
            String(format: "style_summary_single".localized, label)
        }
        
        enum Achievement {
            static func masterTitle(_ dim: String) -> String {
                String(format: "style_ach_master_title".localized, dim)
            }
            static let masterDesc = "style_ach_master_desc".localized
            static let tycoonTitle = "style_ach_tycoon_title".localized
            static let tycoonDesc = "style_ach_tycoon_desc".localized
            static let bloggerTitle = "style_ach_blogger_title".localized
            static let bloggerDesc = "style_ach_blogger_desc".localized
            static let saverTitle = "style_ach_saver_title".localized
            static let saverDesc = "style_ach_saver_desc".localized
        }
    }
    
    // MARK: - 添加衣物
    
    enum AddClothing {
        static let title = "add_clothing_title".localized
        static let selectImage = "add_clothing_select_image".localized
        static let aiRecognize = "add_clothing_ai_recognize".localized
        static let recognizing = "add_clothing_recognizing".localized
        static let category = "add_clothing_category".localized
        static let subcategory = "add_clothing_subcategory".localized
        static let subcategoryPlaceholder = "add_clothing_subcategory_placeholder".localized
        static let brand = "add_clothing_brand".localized
        static let price = "add_clothing_price".localized
        static let materials = "add_clothing_materials".localized
        static let colors = "add_clothing_colors".localized
        static let seasons = "add_clothing_seasons".localized
        static let notes = "add_clothing_notes".localized
        static let success = "add_clothing_success".localized
        static let optional = "add_clothing_optional".localized
        static let setDate = "add_clothing_set_date".localized
        static let purchaseDate = "add_clothing_purchase_date".localized
        static let purchaseLocation = "add_clothing_purchase_location".localized
    }
    
    // MARK: - 详情
    
    enum Detail {
        static let basicInfo = "detail_basic_info".localized
        static let purchaseInfo = "detail_purchase_info".localized
        static let usageStats = "detail_usage_stats".localized
        static let serviceRecord = "detail_service_record".localized
        static let wearCount = "detail_wear_count".localized
        static let lastWorn = "detail_last_worn".localized
        static let createdAt = "detail_created_at".localized
        static let cpv = "detail_cpv".localized
        static let neverWorn = "detail_never_worn".localized
        static let recordWear = "detail_record_wear".localized
        static let copyInfo = "detail_copy_info".localized
        
        static let inspiration = "detail_inspiration".localized
        static let careGuide = "detail_care_guide".localized
        static let noPhoto = "detail_no_photo".localized
        static let clickToAdd = "detail_click_to_add".localized
        static let scan3D = "detail_scan_3d".localized
        static let mode2D = "detail_mode_2d".localized
        static let mode3D = "detail_mode_3d".localized
        static let daysSinceLastWorn = "detail_days_since_last_worn".localized
        static let daysOwned = "detail_days_owned".localized
        static let noRecordsFound = "detail_no_records_found".localized
    }
    
    // MARK: - 时间轴
    
    enum Timeline {
        static let title = "sidebar_timeline".localized
        static let addRecord = "timeline_add_record".localized
        static let emptyTitle = "timeline_empty_title".localized
        static let emptyDescription = "timeline_empty_description".localized
        
        static func itemsCount(_ count: Int) -> String {
            String(format: "timeline_items_count".localized, count)
        }
        
        static func recordCount(_ count: Int) -> String {
            String(format: "timeline_record_count".localized, count)
        }
    }
    
    // MARK: - 设置
    
    enum Settings {
        static let title = "sidebar_settings".localized
        static let weatherService = "settings_weather_service".localized
        static let weatherApiKey = "settings_weather_api_key".localized
        static let getApiKey = "settings_get_api_key".localized
        static let aiRecognition = "settings_ai_recognition".localized
        static let provider = "settings_provider".localized
        static let dataManagement = "settings_data_management".localized
        static let backup = "settings_backup".localized
        static let restore = "settings_restore".localized
        static let about = "settings_about".localized
        static let version = "settings_version".localized
        static let build = "settings_build".localized
        static let designedWithLoveAndAi = "settings_designed_with_love_and_ai".localized
        static let openWeatherMapApiKey = "settings_open_weather_map_api_key".localized
        static let getFreeApiKey = "settings_get_free_api_key".localized
        static let enterApiKey = "settings_enter_api_key".localized
        
        static let restoreConfirmTitle = "settings_restore_confirm_title".localized
        static let restoreConfirmMessage = "settings_restore_confirm_message".localized
        static let restoring = "settings_restoring".localized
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
