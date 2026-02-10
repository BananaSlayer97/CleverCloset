//
//  MeshGradientView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

/// 动态极光网格背景 (Aurora Mesh Gradient)
struct MeshGradientView: View {
    let primaryColor: Color
    @State private var animate = false
    
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                // 背景底色
                AppColors.surfaceBackground.opacity(0.8)
                
                // 动态光晕 1
                Circle()
                    .fill(primaryColor.opacity(0.3))
                    .frame(width: proxy.size.width * 0.8)
                    .blur(radius: 60)
                    .offset(x: animate ? -30 : 30, y: animate ? -30 : 30)
                    .animation(.easeInOut(duration: 5.0).repeatForever(autoreverses: true), value: animate)
                
                // 动态光晕 2
                Circle()
                    .fill(AppColors.secondary.opacity(0.2))
                    .frame(width: proxy.size.width * 0.6)
                    .blur(radius: 50)
                    .offset(x: animate ? 40 : -40, y: animate ? 40 : -20)
                    .animation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true), value: animate)
                
                // 动态光晕 3 (Accent)
                Circle()
                    .fill(AppColors.accent.opacity(0.15))
                    .frame(width: proxy.size.width * 0.5)
                    .blur(radius: 40)
                    .offset(y: animate ? 50 : -50)
                    .animation(.easeInOut(duration: 6.0).repeatForever(autoreverses: true), value: animate)
                
                // 统一的毛玻璃覆盖层，使光晕更柔和
                #if os(macOS)
                VisualEffectView(material: .headerView, blendingMode: .withinWindow)
                    .opacity(0.3)
                #else
                VisualEffectView(style: .systemUltraThinMaterial)
                    .opacity(0.3)
                #endif
            }
            .onAppear {
                animate.toggle()
            }
        }
        .ignoresSafeArea()
    }
}
