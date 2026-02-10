import Foundation

struct AppFormatters {
    /// Formats a double value as a currency string based on the user's current locale.
    static func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = .current
        return formatter.string(from: NSNumber(value: value)) ?? "¥\(String(format: "%.2f", value))"
    }
    
    /// Formats a double value as a simple currency string without decimals if possible.
    static func formatCompactCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        formatter.locale = .current
        return formatter.string(from: NSNumber(value: value)) ?? "¥\(Int(value))"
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
