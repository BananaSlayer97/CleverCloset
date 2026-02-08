//
//  MeshGradientView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import Combine

/// 动态弥散性网格背景 (macOS 适配)
struct MeshGradientView: View {
    var primaryColor: Color = AppColors.primary
    @State private var t: CGFloat = 0.0
    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private var theme: ThemeManager { ThemeManager.shared }
    
    var body: some View {
        if theme.enableMeshGradient {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    // 在 macOS 上使用 Canvas 模拟 Mesh Gradient 效果
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    
                    // 背景色
                    context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(AppColors.surfaceBackground))
                    
                    // 动态色块 1
                    drawBlob(in: context, size: size, color: primaryColor.opacity(0.15), 
                            offset: animate(time, speed: 0.4, radius: 100))
                    
                    // 动态色块 2
                    drawBlob(in: context, size: size, color: AppColors.secondary.opacity(0.1), 
                            offset: animate(time, speed: 0.3, radius: 150, phase: .pi))
                    
                    // 动态色块 3
                    drawBlob(in: context, size: size, color: AppColors.accent.opacity(0.1), 
                            offset: animate(time, speed: 0.5, radius: 120, phase: .pi/2))
                }
                .blur(radius: 60)
                .ignoresSafeArea()
            }
        } else {
            AppColors.surfaceBackground
                .ignoresSafeArea()
        }
    }
    
    private func drawBlob(in context: GraphicsContext, size: CGSize, color: Color, offset: CGPoint) {
        let center = CGPoint(x: size.width/2 + offset.x, y: size.height/2 + offset.y)
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - 200, y: center.y - 200, width: 400, height: 400)),
            with: .radialGradient(Gradient(colors: [color, color.opacity(0)]), 
                                center: center, 
                                startRadius: 0, 
                                endRadius: 200)
        )
    }
    
    private func animate(_ time: TimeInterval, speed: Double, radius: CGFloat, phase: Double = 0) -> CGPoint {
        let angle = time * speed + phase
        return CGPoint(x: CGFloat(Foundation.cos(angle)) * radius, y: CGFloat(Foundation.sin(angle)) * radius)
    }
}
