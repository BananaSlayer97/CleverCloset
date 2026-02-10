import SwiftUI
import Combine

// MARK: - 语言管理器

/// 语言管理器，支持应用内动态切换语言
class LanguageManager: ObservableObject {
    @Published var selectedLanguage: String {
        didSet {
            UserDefaults.standard.set(selectedLanguage, forKey: "app_language")
        }
    }
    
    static let shared = LanguageManager()
    
    // 私有化初始化，确保单例
    private init() {
        self.selectedLanguage = UserDefaults.standard.string(forKey: "app_language") ?? "auto"
    }
    
    /// 当前使用的 Bundle
    var bundle: Bundle {
        if selectedLanguage == "auto" {
            return .main
        }
        guard let path = Bundle.main.path(forResource: selectedLanguage, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return .main
        }
        return bundle
    }
    
    /// 当前使用的 Locale (用于系统控件如 DatePicker)
    var locale: Locale {
        if selectedLanguage == "auto" {
            return .current
        }
        return Locale(identifier: selectedLanguage)
    }
    
    /// 可用语言列表
    enum Language: String, CaseIterable, Identifiable {
        case auto = "auto"
        case en = "en"
        case zhHans = "zh-Hans"
        
        var id: String { rawValue }
        
        var displayName: String {
            switch self {
            case .auto: return L10n.Settings.auto
            case .en: return "English"
            case .zhHans: return "简体中文"
            }
        }
    }
}

// MARK: - 本地化字符串键

/// 应用本地化字符串键枚举
/// 提供类型安全的本地化字符串访问
/// 注意：为了支持即时切换语言，所有属性均必须为计算属性 (static var)
enum L10n {
    
    // MARK: - 通用
    
    enum General {
        static var appName: String { "app_name".localized }
        static var cancel: String { "cancel".localized }
        static var confirm: String { "confirm".localized }
        static var save: String { "save".localized }
        static var delete: String { "delete".localized }
        static var edit: String { "edit".localized }
        static var done: String { "done".localized }
        static var add: String { "add".localized }
        static var close: String { "close".localized }
        static var search: String { "search".localized }
        static var loading: String { "loading".localized }
        static var error: String { "error".localized }
        static var success: String { "success".localized }
        static var warning: String { "warning".localized }
        static var times: String { "general_times".localized }
        static var unknownDate: String { "general_unknown_date".localized }
        static var notSet: String { "general_not_set".localized }
        static var perDay: String { "general_per_day".localized }
        static var perWear: String { "general_per_wear".localized }
        static var neverWorn: String { "general_never_worn".localized }
        
        static func daysCount(_ count: Int) -> String {
            let format = NSLocalizedString("general_days_count", comment: "")
            return String.localizedStringWithFormat(format, count)
        }
        
        static func monthsCount(_ count: Int) -> String {
            let format = NSLocalizedString("general_months_count", comment: "")
            return String.localizedStringWithFormat(format, count)
        }
        
        static func yearsCount(_ count: Int) -> String {
            let format = NSLocalizedString("general_years_count", comment: "")
            return String.localizedStringWithFormat(format, count)
        }
    }
    
    // MARK: - 侧边栏
    
    enum Sidebar {
        static var closet: String { "sidebar_closet".localized }
        static var dashboard: String { "sidebar_dashboard".localized }
        static var recommendation: String { "sidebar_recommendation".localized }
        static var timeline: String { "sidebar_timeline".localized }
        static var settings: String { "sidebar_settings".localized }
        static var profile: String { "sidebar_profile".localized }
        
        static var selectCategory: String { "sidebar_select_category".localized }
    }
    
    // MARK: - 衣橱
    
    enum Closet {
        static var title: String { "closet_title".localized }
        static var emptyTitle: String { "closet_empty_title".localized }
        static var emptyDescription: String { "closet_empty_description".localized }
        static var addClothing: String { "closet_add_clothing".localized }
        static var batchImport: String { "closet_batch_import".localized }
        static var searchPlaceholder: String { "closet_search_placeholder".localized }
        static var listMode: String { "closet_list_mode".localized }
        static var gridMode: String { "closet_grid_mode".localized }
        static var showAsGrid: String { "closet_show_as_grid".localized }
        static var showAsList: String { "closet_show_as_list".localized }
        static var releaseToImport: String { "closet_release_to_import".localized }
        static var previewCenter: String { "closet_preview_center".localized }
        static var previewDescription: String { "closet_preview_description".localized }
        static var viewModeList: String { "closet_view_mode_list".localized }
        static var viewModeGrid: String { "closet_view_mode_grid".localized }
    }
    
    // MARK: - 仪表盘
    
    enum Dashboard {
        static var title: String { "sidebar_dashboard".localized }
        static var greetingMorning: String { "dashboard_greeting_morning".localized }
        static var greetingAfternoon: String { "dashboard_greeting_afternoon".localized }
        static var greetingEvening: String { "dashboard_greeting_evening".localized }
        static var welcome: String { "dashboard_welcome".localized }
        static var totalItems: String { "dashboard_total_items".localized }
        static var totalWears: String { "dashboard_total_wears".localized }
        static var closetValue: String { "dashboard_closet_value".localized }
        static var avgCpv: String { "dashboard_avg_cpv".localized }
        static var idleItems: String { "dashboard_idle_items".localized }
        static var avgWear: String { "dashboard_avg_wear".localized }
        static var mostWorn: String { "dashboard_most_worn".localized }
        static var leastWorn: String { "dashboard_least_worn".localized }
        
        static var predictiveTips: String { "dashboard_predictive_tips".localized }
        static var styleDNAFull: String { "dashboard_style_dna_full".localized }
        static var styleAchievement: String { "dashboard_style_achievement".localized }
        static var colorStyle: String { "dashboard_color_style".localized }
        static var colorAnalysis: String { "dashboard_color_analysis".localized }
        static var highCPV: String { "dashboard_high_cpv".localized }
        static var dataReport: String { "dashboard_data_report".localized }
        static var exportReport: String { "dashboard_export_report".localized }
        
        static func milestone(_ count: Int) -> String {
            String(format: "dashboard_milestone".localized, count)
        }
    }
    
    // MARK: - 推荐
    
    enum Recommendation {
        static var title: String { "sidebar_recommendation".localized }
        static var today: String { "recommendation_today".localized }
        static var refresh: String { "recommendation_refresh".localized }
        static var wearThis: String { "recommendation_wear_this".localized }
        static var emptyTitle: String { "recommendation_empty_title".localized }
        static var emptyDescription: String { "recommendation_empty_description".localized }
        static var confirmTitle: String { "recommendation_confirm_title".localized }
        static var saved: String { "recommendation_saved".localized }
        
        static var analyzing: String { "recommendation_analyzing".localized }
        static var locationNotice: String { "recommendation_location_notice".localized }
        
        static func cardIndex(_ index: Int) -> String {
            String(format: "recommendation_card_index".localized, index)
        }
        static var viewDetails: String { "recommendation_view_details".localized }
        static var detailsTitle: String { "recommendation_details_title".localized }
        static var includedItems: String { "recommendation_included_items".localized }
        static var unnamedItem: String { "recommendation_unnamed_item".localized }
        static var reasonTitle: String { "recommendation_reason_title".localized }
        static var confirmOutfit: String { "recommendation_confirm_outfit".localized }
        static var date: String { "recommendation_date".localized }
        static var addNote: String { "recommendation_add_note".localized }
        static var confirmExecution: String { "recommendation_confirm_execution".localized }
        static var savedToast: String { "recommendation_saved_toast".localized }
        static var errorContext: String { "recommendation_error_context".localized }
    }
    
    enum Weather {
        static var feelsLike: String { "weather_feels_like".localized }
        static var humidity: String { "weather_humidity".localized }
        static var windSpeed: String { "weather_wind_speed".localized }
        static var visibility: String { "weather_visibility".localized }
    }

    // MARK: - 风格护照
    
    enum StylePassport {
        static var title: String { "style_passport_title".localized }
        static var titleEn: String { "style_passport_title_en".localized }
        static var verified: String { "style_passport_verified".localized }
        static var name: String { "style_passport_name".localized }
        static var issuedBy: String { "style_passport_issued_by".localized }
        static var primaryStyle: String { "style_passport_primary_style".localized }
        static var dnaSummary: String { "style_passport_dna_summary".localized }
        static var signatureItems: String { "style_passport_signature_items".localized }
        static var footer: String { "style_passport_footer".localized }
        static var share: String { "style_passport_share".localized }
        static var issuedByAI: String { "style_passport_issued_by_ai".localized }
        static var unknown: String { "style_passport_unknown".localized }
    }
    
    // MARK: - 风格分析
    
    enum Style {
        enum Dimension {
            static var minimalist: String { "style_dim_minimalist".localized }
            static var professional: String { "style_dim_professional".localized }
            static var casual: String { "style_dim_casual".localized }
            static var sporty: String { "style_dim_sporty".localized }
            static var elegant: String { "style_dim_elegant".localized }
        }
        
        static var explorationDescription: String { "style_exploration_description".localized }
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
            static var masterDesc: String { "style_ach_master_desc".localized }
            static var tycoonTitle: String { "style_ach_tycoon_title".localized }
            static var tycoonDesc: String { "style_ach_tycoon_desc".localized }
            static var bloggerTitle: String { "style_ach_blogger_title".localized }
            static var bloggerDesc: String { "style_ach_blogger_desc".localized }
            static var saverTitle: String { "style_ach_saver_title".localized }
            static var saverDesc: String { "style_ach_saver_desc".localized }
        }
    }
    
    // MARK: - 添加衣物
    
    enum AddClothing {
        static var title: String { "add_clothing_title".localized }
        static var selectImage: String { "add_clothing_select_image".localized }
        static var aiRecognize: String { "add_clothing_ai_recognize".localized }
        static var recognizing: String { "add_clothing_recognizing".localized }
        static var category: String { "add_clothing_category".localized }
        static var subcategory: String { "add_clothing_subcategory".localized }
        static var subcategoryPlaceholder: String { "add_clothing_subcategory_placeholder".localized }
        static var brand: String { "add_clothing_brand".localized }
        static var price: String { "add_clothing_price".localized }
        static var materials: String { "add_clothing_materials".localized }
        static var colors: String { "add_clothing_colors".localized }
        static var seasons: String { "add_clothing_seasons".localized }
        static var notes: String { "add_clothing_notes".localized }
        static var success: String { "add_clothing_success".localized }
        static var optional: String { "add_clothing_optional".localized }
        static var setDate: String { "add_clothing_set_date".localized }
        static var purchaseDate: String { "add_clothing_purchase_date".localized }
        static var purchaseLocation: String { "add_clothing_purchase_location".localized }
        static var applicableSeasons: String { "add_clothing_applicable_seasons".localized }
        static var saveFailed: String { "add_clothing_save_failed".localized }
        static var ok: String { "add_clothing_ok".localized }
        static let errorNoAIConfig = "add_clothing_error_no_ai_config".localized
        static var errorAIRecognitionFailed: String { "add_clothing_error_ai_recognition_failed".localized }
        static var aiDescription: String { "add_clothing_ai_description".localized }
        static var aiSuggestions: String { "add_clothing_ai_suggestions".localized }
    }
    
    // MARK: - 详情
    
    enum Detail {
        static var basicInfo: String { "detail_basic_info".localized }
        static var purchaseInfo: String { "detail_purchase_info".localized }
        static var usageStats: String { "detail_usage_stats".localized }
        static var serviceRecord: String { "detail_service_record".localized }
        static var wearCount: String { "detail_wear_count".localized }
        static var lastWorn: String { "detail_last_worn".localized }
        static var createdAt: String { "detail_created_at".localized }
        static var cpv: String { "detail_cpv".localized }
        static var neverWorn: String { "detail_never_worn".localized }
        static var recordWear: String { "detail_record_wear".localized }
        static var copyInfo: String { "detail_copy_info".localized }
        
        static var inspiration: String { "detail_inspiration".localized }
        static var careGuide: String { "detail_care_guide".localized }
        static var style: String { "detail_style".localized }
        static var fit: String { "detail_fit".localized }
        static var pattern: String { "detail_pattern".localized }
        static var occasion: String { "detail_occasion".localized }
        static var aiDescription: String { "detail_ai_description".localized }
        static var noPhoto: String { "detail_no_photo".localized }
        static var clickToAdd: String { "detail_click_to_add".localized }
        static var scan3D: String { "detail_scan_3d".localized }
        static var mode2D: String { "detail_mode_2d".localized }
        static var mode3D: String { "detail_mode_3d".localized }
        static var daysSinceLastWorn: String { "detail_days_since_last_worn".localized }
        static var daysOwned: String { "detail_days_owned".localized }
        static var noRecordsFound: String { "detail_no_records_found".localized }
    }
    
    // MARK: - 时间轴
    
    enum Timeline {
        static var title: String { "sidebar_timeline".localized }
        static var addRecord: String { "timeline_add_record".localized }
        static var emptyTitle: String { "timeline_empty_title".localized }
        static var emptyDescription: String { "timeline_empty_description".localized }
        
        static func itemsCount(_ count: Int) -> String {
            String(format: "timeline_items_count".localized, count)
        }
        
        static func recordCount(_ count: Int) -> String {
            String(format: "timeline_record_count".localized, count)
        }
    }
    
    // MARK: - 设置
    
    enum Settings {
        static var title: String { "sidebar_settings".localized }
        static var weatherService: String { "settings_weather_service".localized }
        static var weatherApiKey: String { "settings_weather_api_key".localized }
        static var getApiKey: String { "settings_get_api_key".localized }
        static var aiRecognition: String { "settings_ai_recognition".localized }
        static var provider: String { "settings_provider".localized }
        static var dataManagement: String { "settings_data_management".localized }
        static var backup: String { "settings_backup".localized }
        static var restore: String { "settings_restore".localized }
        static var about: String { "settings_about".localized }
        static var version: String { "settings_version".localized }
        static var build: String { "settings_build".localized }
        static var designedWithLoveAndAi: String { "settings_designed_with_love_and_ai".localized }
        static var openWeatherMapApiKey: String { "settings_open_weather_map_api_key".localized }
        static var getFreeApiKey: String { "settings_get_free_api_key".localized }
        static var enterApiKey: String { "settings_enter_api_key".localized }
        
        static var restoreConfirmTitle: String { "settings_restore_confirm_title".localized }
        static var restoreConfirmMessage: String { "settings_restore_confirm_message".localized }
        static var restoring: String { "settings_restoring".localized }
        
        static var languageAndRegion: String { "settings_language_and_region".localized }
        static var language: String { "settings_language".localized }
        static var currency: String { "settings_currency".localized }
        static var auto: String { "settings_auto".localized }
        
        enum Theme {
            static var title: String { "settings_theme_title".localized }
            static var premium: String { "settings_theme_premium".localized }
            static var classic: String { "settings_theme_classic".localized }
            static var midnight: String { "settings_theme_midnight".localized }
            static var sunset: String { "settings_theme_sunset".localized }
            static var aurora: String { "settings_theme_aurora".localized }
        }
    }

    
    // MARK: - 错误
    
    enum Error {
        static var saveFailed: String { "error_save_failed".localized }
        static var loadFailed: String { "error_load_failed".localized }
        static var network: String { "error_network".localized }
        static var aiService: String { "error_ai_service".localized }
        static var tryAgain: String { "error_try_again".localized }
    }
    
    // MARK: - 衣物项
    
    enum ClothingItem {
        static var notSet: String { "general_not_set".localized }
        static var noPurchaseDate: String { "clothing_item_no_purchase_date".localized }
        static var neverWorn: String { "general_never_worn".localized }
        static var perDay: String { "general_per_day".localized }
        static var perWear: String { "general_per_wear".localized }
        static var notWornYet: String { "clothing_item_not_worn_yet".localized }
        
        static func daysOwned(_ count: Int) -> String {
            let format = NSLocalizedString("general_days_count", comment: "")
            return String.localizedStringWithFormat(format, count)
        }
        
        static func monthsOwned(_ count: Int) -> String {
            let format = NSLocalizedString("general_months_count", comment: "")
            return String.localizedStringWithFormat(format, count)
        }
        
        static func yearsOwned(_ count: Int) -> String {
            let format = NSLocalizedString("general_years_count", comment: "")
            return String.localizedStringWithFormat(format, count)
        }
        
        static func costPerDay(_ amount: String) -> String {
            String.localizedStringWithFormat("clothing_item_cost_per_day_format".localized, amount)
        }
        
        static func costPerWear(_ amount: String) -> String {
            String.localizedStringWithFormat("clothing_item_cost_per_wear_format".localized, amount)
        }
    }
    
    // MARK: - 筛选与排序
    
    enum Filter {
        static var title: String { "filter_title".localized }
        static var sectionSort: String { "filter_section_sort".localized }
        static var sectionCategory: String { "filter_section_category".localized }
        static var sectionSeason: String { "filter_section_season".localized }
        static var sectionColor: String { "filter_section_color".localized }
        static var reset: String { "filter_reset".localized }
        static var done: String { "filter_done".localized }
    }
    
    // MARK: - 智能语义搜索
    
    enum SemanticSearch {
        static var title: String { "semantic_title".localized }
        static var subtitle: String { "semantic_subtitle".localized }
        static var placeholder: String { "semantic_placeholder".localized }
        static var suggestionsTitle: String { "semantic_suggestions_title".localized }
        static var tip: String { "semantic_tip".localized }
        static var analyzing: String { "semantic_analyzing".localized }
        
        static func resultToast(_ filter: String) -> String {
            String(format: "semantic_result_toast".localized, filter)
        }
        
        static var suggestion1: String { "semantic_suggestion_1".localized }
        static var suggestion2: String { "semantic_suggestion_2".localized }
        static var suggestion3: String { "semantic_suggestion_3".localized }
        static var suggestion4: String { "semantic_suggestion_4".localized }
        static var suggestion5: String { "semantic_suggestion_5".localized }
        static var suggestion6: String { "semantic_suggestion_6".localized }
    }

    // MARK: - Toast
    
    enum Toast {
        static var itemRemoved: String { "toast_item_removed".localized }
        static var wearRecorded: String { "toast_wear_recorded".localized }
        static var copied: String { "toast_copied".localized }
    }
}

// MARK: - String 扩展

extension String {
    /// 获取本地化字符串
    var localized: String {
        LanguageManager.shared.bundle.localizedString(forKey: self, value: nil, table: nil)
    }
    
    /// 带参数的本地化字符串
    func localized(with arguments: CVarArg...) -> String {
        String(format: self.localized, arguments: arguments)
    }
}
