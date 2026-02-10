import SwiftUI
#if os(iOS)
import UIKit
#endif

class HapticManager {
    static let shared = HapticManager()
    
    private init() {}
    
    enum FeedbackStyle {
        case light, medium, heavy, rigid, soft
        case success, warning, error
        case selection
    }
    
    func trigger(_ style: FeedbackStyle) {
        #if os(iOS)
        switch style {
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .heavy: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .rigid: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        case .soft: UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        }
        #elseif os(macOS)
        // macOS logic if needed (e.g. NSHapticFeedbackManager) or empty
        #endif
    }
    
    // Convenience methods
    func light() { trigger(.light) }
    func medium() { trigger(.medium) }
    func heavy() { trigger(.heavy) }
    func rigid() { trigger(.rigid) }
    func soft() { trigger(.soft) }
    func success() { trigger(.success) }
    func warning() { trigger(.warning) }
    func error() { trigger(.error) }
    func selection() { trigger(.selection) }
    
    // Legacy support wrapper
    func impact(style: FeedbackStyle) {
        trigger(style)
    }
}
