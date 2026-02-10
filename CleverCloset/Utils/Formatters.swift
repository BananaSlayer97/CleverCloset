import Foundation
import SwiftUI

/// 支持的货币单位
enum AppCurrency: String, CaseIterable, Identifiable {
    case auto = "auto"
    case cny = "CNY"
    case usd = "USD"
    
    var id: String { rawValue }
    
    var symbol: String {
        switch self {
        case .auto: return "" // Follows locale
        case .cny: return "¥"
        case .usd: return "$"
        }
    }
    
    var displayName: String {
        switch self {
        case .auto: return L10n.Settings.auto
        case .cny: return "CNY (¥)"
        case .usd: return "USD ($)"
        }
    }
}

struct AppFormatters {
    @AppStorage("app_currency") static var selectedCurrency: AppCurrency = .auto
    
    /// Formats a double value as a currency string based on selected settings.
    static func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        
        if selectedCurrency == .auto {
            formatter.locale = .current
        } else {
            formatter.currencyCode = selectedCurrency.rawValue
            // Ensure the symbol matches the code if we've overridden it
            formatter.locale = Locale(identifier: selectedCurrency == .cny ? "zh_CN" : "en_US")
        }
        
        return formatter.string(from: NSNumber(value: value)) ?? "\(selectedCurrency.symbol)\(String(format: "%.2f", value))"
    }
    
    /// Formats a double value as a simple currency string without decimals if possible.
    static func formatCompactCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        
        if selectedCurrency == .auto {
            formatter.locale = .current
        } else {
            formatter.currencyCode = selectedCurrency.rawValue
            formatter.locale = Locale(identifier: selectedCurrency == .cny ? "zh_CN" : "en_US")
        }
        
        return formatter.string(from: NSNumber(value: value)) ?? "\(selectedCurrency.symbol)\(Int(value))"
    }

    /// Formats a double value as a currency string based on selected settings.
    static func currency(_ value: Double) -> String {
        formatCurrency(value)
    }

    /// Formats a double value as a simple currency string without decimals if possible.
    static func compactCurrency(_ value: Double) -> String {
        formatCompactCurrency(value)
    }
}

extension Double {
    var formattedCurrency: String {
        AppFormatters.formatCurrency(self)
    }
    
    var formattedCompactCurrency: String {
        AppFormatters.formatCompactCurrency(self)
    }
}
