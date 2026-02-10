//
//  LiquidGlass.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Liquid Glass 2.0 核心视觉修饰符
struct LiquidGlassModifier: ViewModifier {
    var radius: CGFloat
    var opacity: Double? = nil
    var borderColor: Color = .white.opacity(0.2)
    var atmosphereTint: Color = .clear
    
    @State private var isHovered = false
    @State private var mouseLocation: CGPoint = .zero
    @Environment(\.colorScheme) var colorScheme
    private var theme: ThemeManager { ThemeManager.shared }
    
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    // 1. 基底模糊 (支持氛围渲染)
                    atmosphereTint
                    
                    #if os(macOS)
                    VisualEffectView(material: .hudWindow, blendingMode: .withinWindow)
                        .opacity(opacity ?? theme.glassOpacity)
                    #else
                    VisualEffectView(style: .systemUltraThinMaterial)
                        .opacity(opacity ?? theme.glassOpacity)
                    #endif
                    
                    // 2. 噪点颗粒感 (纹理)
                    Image(systemName: "circle.fill")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(theme.glassNoiseIntensity)
                        .blendMode(.overlay)
                        
                    // 动态内发光 (Phase 12/13 升级)
                    if isHovered {
                        GeometryReader { geo in
                            Circle()
                                .fill(RadialGradient(
                                    colors: [
                                        (colorScheme == .dark ? Color.white : Color.blue).opacity(isHovered ? 0.18 : 0.05),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 120
                                ))
                                .frame(width: 240, height: 240)
                                // 响应式高光随动 (Phase 13)
                                .offset(
                                    x: (mouseLocation.x - geo.size.width / 2) * 1.2 + geo.size.width / 2 - 120,
                                    y: (mouseLocation.y - geo.size.height / 2) * 1.2 + geo.size.height / 2 - 120
                                )
                                .blur(radius: 25)
                                .blendMode(.screen)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay {
                // 3. 边缘高光 (内发光)
                RoundedRectangle(cornerRadius: radius)
                    .stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(isHovered ? 0.5 : (0.35 * theme.glassBlurIntensity)),
                                .white.opacity(0.05),
                                .black.opacity(0.05),
                                .black.opacity(isHovered ? 0.2 : (0.15 * theme.glassBlurIntensity))
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isHovered ? 1.2 : 0.8
                    )
            }
            // 4. 环境光感阴影
            .shadow(color: .black.opacity(isHovered ? 0.1 : 0.06), radius: isHovered ? 15 : 1, x: 0, y: isHovered ? 10 : 1)
            .shadow(color: .black.opacity(0.12 * theme.glassBlurIntensity), radius: isHovered ? 20 : 12, x: 0, y: isHovered ? 12 : 8)
            #if os(macOS)
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    isHovered = true
                    mouseLocation = location
                case .ended:
                    isHovered = false
                }
            }
            #endif
            .animation(AppAnimations.liquid, value: isHovered)
    }
}

/// 跨平台视觉效果视图包装 (毛玻璃)
struct VisualEffectView: View {
    #if os(macOS)
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    #else
    var style: UIBlurEffect.Style
    #endif
    
    var body: some View {
        #if os(macOS)
        MacVisualEffectView(material: material, blendingMode: blendingMode)
        #else
        IOSVisualEffectView(style: style)
        #endif
    }
}

#if os(macOS)
struct MacVisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
#else
struct IOSVisualEffectView: UIViewRepresentable {
    var style: UIBlurEffect.Style
    
    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: style)
    }
}
#endif
