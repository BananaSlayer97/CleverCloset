//
//  GlassCard.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

/// 极具质感的玻璃拟态卡片容器
struct GlassCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 16
    
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .liquidGlassBackground()
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}
