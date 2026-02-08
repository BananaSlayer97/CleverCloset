//
//  SkeletonView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

/// 优雅的骨架屏占位组件
struct SkeletonView: View {
    @State private var isAnimating = false
    
    init() {}
    
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(
                LinearGradient(
                    colors: [
                        Color.primary.opacity(0.05),
                        Color.primary.opacity(0.12),
                        Color.primary.opacity(0.05)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .mask(RoundedRectangle(cornerRadius: 8))
            .overlay(
                GeometryReader { geo in
                    Color.white.opacity(0.2)
                        .frame(width: geo.size.width * 0.3)
                        .blur(radius: 20)
                        .offset(x: isAnimating ? geo.size.width : -geo.size.width * 0.5)
                }
            )
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    isAnimating = true
                }
            }
    }
}
