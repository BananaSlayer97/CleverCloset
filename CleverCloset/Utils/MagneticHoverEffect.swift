//
//  MagneticHoverEffect.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI

/// 磁吸悬停效果：视图会向鼠标位置轻微倾斜/移动
struct MagneticHoverEffect: ViewModifier {
    @State private var offset: CGSize = .zero
    @State private var isHovered: Bool = false
    
    var strength: CGFloat = 8.0 // 磁吸强度
    
    func body(content: Content) -> some View {
        content
            .offset(offset)
            .scaleEffect(isHovered ? 1.05 : 1.0)
            .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.7), value: offset)
            .animation(.spring(), value: isHovered)
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    isHovered = true
                    // 计算偏移量：相对于中心点的位移
                    // 假设视图大小约为 40-100 (典型按钮)
                    // 我们做一个简单的归一化处理
                    let dx = (location.x - 20) / 20 * strength
                    let dy = (location.y - 20) / 20 * strength
                    offset = CGSize(width: dx, height: dy)
                case .ended:
                    isHovered = false
                    offset = .zero
                }
            }
    }
}

extension View {
    func magneticHover(strength: CGFloat = 6.0) -> some View {
        self.modifier(MagneticHoverEffect(strength: strength))
    }
}
