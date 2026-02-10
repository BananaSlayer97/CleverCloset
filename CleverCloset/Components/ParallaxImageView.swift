//
//  ParallaxImageView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import CoreMotion

struct ParallaxImageView: View {
    @StateObject private var motion = MotionManager.shared
    
    let image: PlatformImage
    
    // 最大偏移量 (像素)
    var maxOffset: CGFloat = 20.0
    
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                // 背景层 (Shadow/Glow)
                // 反向移动，制造深度感
                Image(platformImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .blur(radius: 10)
                    .opacity(0.3)
                    .offset(x: -CGFloat(motion.roll) * maxOffset * 1.5, y: CGFloat(motion.pitch) * maxOffset * 1.5)
                    .scaleEffect(1.05)
                
                // 主体层
                // 正向移动
                Image(platformImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .shadow(color: .black.opacity(0.2), radius: 5, x: CGFloat(motion.roll) * 10, y: CGFloat(motion.pitch) * 10)
                    .rotation3DEffect(
                        .degrees(motion.roll * 5),
                        axis: (x: 0, y: 1, z: 0)
                    )
                    .rotation3DEffect(
                        .degrees(-motion.pitch * 5),
                        axis: (x: 1, y: 0, z: 0)
                    )
                    .offset(x: CGFloat(motion.roll) * maxOffset, y: -CGFloat(motion.pitch) * maxOffset)
            }
            // 确保内容居中
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped() // 防止溢出
            .onAppear {
                motion.startUpdates()
            }
        }
    }
}

#if DEBUG
struct ParallaxImageView_Previews: PreviewProvider {
    static var previews: some View {
        // 使用一个占位图或颜色块
        ZStack {
            Color.gray
            Text("Parallax Image")
                .foregroundColor(.white)
        }
        .frame(width: 300, height: 400)
    }
}
#endif
