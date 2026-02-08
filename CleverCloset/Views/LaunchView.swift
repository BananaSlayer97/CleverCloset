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
    
    var body: some View {
        ZStack {
            // 背景渐变
            AppColors.gradientPrimary
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // Logo 区域
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 140, height: 140)
                        .blur(radius: blurRadius)
                    
                    Image(systemName: "tshirt.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.white)
                }
                .scaleEffect(iconScale)
                .opacity(iconOpacity)
                
                VStack(spacing: 8) {
                    Text("CleverCloset")
                        .font(AppFonts.title(36))
                        .foregroundColor(.white)
                        .tracking(2)
                    
                    Text("AI 驱动的智能衣橱")
                        .font(AppFonts.body(16))
                        .foregroundColor(.white.opacity(0.8))
                        .tracking(1)
                }
                .opacity(textOpacity)
                .offset(y: textOpacity == 1 ? 0 : 10)
                
                Spacer()
                
                // 底部标语
                Text("Manage your style, redefine your closet.")
                    .font(AppFonts.caption(12))
                    .foregroundColor(.white.opacity(0.5))
                    .padding(.bottom, 20)
                    .opacity(textOpacity)
            }
        }
        .onAppear {
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 1.0)) {
                    iconScale = 1.0
                    iconOpacity = 1.0
                    blurRadius = 0
                }
                
                withAnimation(.easeOut(duration: 1.0).delay(0.5)) {
                    textOpacity = 1.0
                }
            }
        }
    }
}

#Preview {
    LaunchView()
}
