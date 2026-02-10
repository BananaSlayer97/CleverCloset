//
//  LaunchView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct LaunchView: View {
    @State private var iconScale: CGFloat = 0.8
    @State private var iconOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var blurRadius: CGFloat = 10
    
    // Phase 13: 叙事动效状态
    @State private var currentSymbol = "tshirt.fill"
    @State private var meshPoints: [SIMD2<Float>] = [
        [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
        [0.0, 0.5], [0.5, 0.5], [1.0, 0.5],
        [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
    ]
    
    // Cinematic Exit Transitions
    @Binding var isLaunchComplete: Bool
    @State private var contentScale: CGFloat = 1.0
    @State private var contentOpacity: Double = 1.0
    
    var body: some View {
        ZStack {
            // 动态流体背景 (Phase 13)
            MeshGradient(width: 3, height: 3, points: meshPoints, colors: [
                AppColors.primary.opacity(0.8), AppColors.secondary.opacity(0.6), AppColors.primary,
                AppColors.secondary, AppColors.primary.opacity(0.5), AppColors.secondary.opacity(0.7),
                AppColors.primary.opacity(0.9), AppColors.primary, AppColors.secondary
            ])
            .ignoresSafeArea()
            .hueRotation(.degrees(iconOpacity * 30)) // 随出现变色
            
            VStack(spacing: 24) {
                Spacer()
                
                // Logo 叙事区域 (Phase 13)
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 140, height: 140)
                        .blur(radius: blurRadius)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                .scaleEffect(isLaunchComplete ? 20 : 1) // Ring Explodes Outwards
                                .opacity(isLaunchComplete ? 0 : 1)
                        )
                    
                    Image(systemName: currentSymbol)
                        .font(.system(size: 60))
                        .foregroundColor(.white)
                        .contentTransition(.symbolEffect(.replace)) // SF Symbols 17+ 连贯切换
                        .scaleEffect(isLaunchComplete ? 0.1 : 1) // Icon shrinks into nothing
                        .opacity(isLaunchComplete ? 0 : 1)
                }
                .scaleEffect(iconScale)
                .opacity(iconOpacity)
                .shadow(color: .white.opacity(0.3), radius: 20, x: 0, y: 10)
                
                VStack(spacing: 8) {
                    Text("CleverCloset")
                        .font(AppFonts.title(36).weight(.bold))
                        .foregroundColor(.white)
                        .tracking(2)
                    
                    Text("AI 驱动的智能衣橱")
                        .font(AppFonts.body(16))
                        .foregroundColor(.white.opacity(0.8))
                        .tracking(1)
                }
                .opacity(textOpacity)
                .offset(y: textOpacity == 1 ? 0 : 10)
                .scaleEffect(isLaunchComplete ? 1.5 : 1) // Text zooms in at camera
                .opacity(isLaunchComplete ? 0 : 1)
                
                Spacer()
                
                // 进度条微动效
                Capsule()
                    .fill(.white.opacity(0.2))
                    .frame(width: 100, height: 4)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(.white)
                            .frame(width: iconOpacity * 100, height: 4)
                    }
                    .padding(.bottom, 40)
                    .opacity(textOpacity)
            }
        }
        .scaleEffect(contentScale) // Whole view zooms in
        .opacity(contentOpacity)
        .onAppear {
            startAnimations()
        }
    }
    
    private func startAnimations() {
        HapticManager.shared.light()
        
        // 1. 基础出场
        withAnimation(.spring(response: 1.2, dampingFraction: 0.8)) {
            iconScale = 1.0
            iconOpacity = 1.0
            blurRadius = 0
        }
        
        // 2. 文字入场
        withAnimation(.easeOut(duration: 1.0).delay(0.5)) {
            textOpacity = 1.0
        }
        
        // 3. 符号叙事切换 (Phase 13)
        let symbols = ["sparkles", "heart.fill", "tshirt.fill"]
        for (index, symbol) in symbols.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index + 1) * 0.8) {
                withAnimation(.spring()) {
                    currentSymbol = symbol
                    HapticManager.shared.soft() // Subtle tap on symbol change
                }
            }
        }
        
        // 4. 背景流体动画
        withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
            meshPoints[4] = [0.2, 0.4]
            meshPoints[1] = [0.4, 0.1]
            meshPoints[7] = [0.6, 0.9]
        }
        
        // 5. Cinematic Exit (Zoom In Transition)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            HapticManager.shared.success() // Success haptic before entry
            withAnimation(.easeIn(duration: 0.4)) {
                isLaunchComplete = true // Triggers internal element animations
                contentScale = 1.5      // Zoom camera in
                contentOpacity = 0      // Fade out to reveal ContentView
            }
        }
    }
}

#Preview {
    LaunchView(isLaunchComplete: .constant(false))
}
#Preview {
    LaunchView()
}
