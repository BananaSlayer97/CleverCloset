//
//  DesignExtensions.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

extension View {
    /// 简单的分割线包装
    func divider() -> some View {
        VStack(spacing: 0) {
            self
            Divider()
        }
    }
    
    /// 高级玻璃背景封装 (Liquid Glass 2.0 + Phase 9 Atmosphere)
    func liquidGlassBackground(radius: CGFloat = 16, opacity: Double? = nil, borderColor: Color = .white.opacity(0.2), atmosphereTint: Color = .clear) -> some View {
        modifier(LiquidGlassModifier(radius: radius, opacity: opacity, borderColor: borderColor, atmosphereTint: atmosphereTint))
    }
    
    /// 3D 浮动效果
    func floatingEffect() -> some View {
        self.modifier(FloatingModifier())
    }
    
    /// 通用悬停缩放与阴影效果 (macOS 兼容)
    func ccHoverEffect() -> some View {
        self.modifier(HoverEffect())
    }
    
    /// 触发系统级触感反馈 (Phase 12)
    func hapticFeedback(_ pattern: NSHapticFeedbackManager.FeedbackPattern = .generic) -> some View {
        self.simultaneousGesture(TapGesture().onEnded {
            HapticManager.shared.play(pattern)
        })
    }
    
    /// 脉冲发光效果 (Phase 12)
    func pulseEffect(isActive: Bool = true) -> some View {
        self.modifier(PulseModifier(isActive: isActive))
    }
    
    /// 涟漪扩散动效 (Phase 13)
    func rippleEffect() -> some View {
        self.modifier(RippleModifier())
    }
    
    /// 交互式点击缩放反馈 (Phase 13)
    func ccTapEffect() -> some View {
        self.modifier(TapScaleModifier())
    }
}

extension Color {
    /// 十六进制色彩初始化
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
