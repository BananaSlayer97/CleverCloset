//
//  ViewModifiers.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - 基础悬停效果
struct HoverEffect: ViewModifier {
    @State private var isHovered = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .shadow(color: .black.opacity(isHovered ? 0.12 : 0.04), radius: isHovered ? 10 : 4, x: 0, y: isHovered ? 5 : 2)
            .animation(AppAnimations.liquid, value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// MARK: - 3D 浮动效果
struct FloatingModifier: ViewModifier {
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    
    func body(content: Content) -> some View {
        content
            .offset(offset)
            .rotation3DEffect(.degrees(rotation), axis: (x: 1, y: 1, z: 0))
            .onHover { hovering in
                withAnimation(.interactiveSpring(response: 0.5, dampingFraction: 0.6)) {
                    offset = hovering ? CGSize(width: -2, height: -4) : .zero
                    rotation = hovering ? 2 : 0
                }
            }
    }
}

// MARK: - 点击缩放反馈
struct TapScaleModifier: ViewModifier {
    @State private var isPressed = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.5), value: isPressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in 
                        if !isPressed {
                            HapticManager.shared.light()
                            isPressed = true 
                        }
                    }
                    .onEnded { _ in isPressed = false }
            )
    }
}

// MARK: - 脉冲呼吸效果
struct PulseModifier: ViewModifier {
    let isActive: Bool
    @State private var pulse: CGFloat = 1.0
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(pulse)
            .opacity(2.0 - Double(pulse))
            .onAppear {
                if isActive {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
                        pulse = 1.4
                    }
                }
            }
    }
}

// MARK: - 涟漪扩散效果
struct RippleModifier: ViewModifier {
    @State private var rippleScale: CGFloat = 1.0
    @State private var rippleOpacity: Double = 0
    
    func body(content: Content) -> some View {
        content
            .overlay {
                Circle()
                    .stroke(AppColors.primary.opacity(rippleOpacity), lineWidth: 1.5)
                    .scaleEffect(rippleScale)
            }
            .onAppear {
                withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                    rippleScale = 2.5
                    rippleOpacity = 0.6
                }
                withAnimation(.easeOut(duration: 1.5).delay(0.3).repeatForever(autoreverses: false)) {
                    rippleOpacity = 0
                }
            }
    }
}
