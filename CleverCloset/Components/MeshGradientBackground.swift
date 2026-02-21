//
//  MeshGradientBackground.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI

struct MeshGradientBackground: View {
    @State private var t: CGFloat = 0.0
    @State private var dragOffset: CGSize = .zero
    
    // Premium color palette: Magma / Aurora
    let colors: [Color] = [
        Color(hex: "E0C3FC"), // Lavender
        Color(hex: "8EC5FC"), // Soft Blue
        Color(hex: "CBF1F5"), // Cyan
        Color(hex: "A6FFCB"), // Mint
        Color(hex: "FFD3B5"), // Peach
        Color(hex: "FF9A9E"), // Pink
        Color(hex: "6C5CE7").opacity(0.3) // Deep Purple Accent
    ]
    
    var body: some View {
        ZStack {
            // Base
            Color(hex: "F5F7FA").ignoresSafeArea()
            
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                
                ZStack {
                    // Moving Orbs with "Breathing" math
                    
                    // Orb 1: Large smooth movement
                    Circle()
                        .fill(colors[0])
                        .frame(width: w * 0.8, height: w * 0.8)
                        .blur(radius: 80)
                        .offset(x: w * 0.2 * cos(t * 0.5), y: h * 0.2 * sin(t * 0.5))
                    
                    // Orb 2: Counter movement
                    Circle()
                        .fill(colors[1])
                        .frame(width: w * 0.7, height: w * 0.7)
                        .blur(radius: 60)
                        .offset(x: -w * 0.2 * cos(t * 0.6), y: -h * 0.15 * sin(t * 0.6))
                    
                    // Orb 3: Wandering accent
                    Circle()
                        .fill(colors[5])
                        .frame(width: w * 0.5, height: w * 0.5)
                        .blur(radius: 50)
                        .offset(x: w * 0.3 * sin(t * 0.4), y: h * 0.3 * cos(t * 0.4))
                        .opacity(0.6)
                    
                    // Orb 4: Mouse/Touch Interaction Follower (Lagged)
                    Circle()
                        .fill(colors[2])
                        .frame(width: w * 0.4, height: w * 0.4)
                        .blur(radius: 40)
                        .offset(x: dragOffset.width * 0.5, y: dragOffset.height * 0.5)
                        .animation(.spring(response: 2.0, dampingFraction: 0.8), value: dragOffset)
                }
                .position(x: w/2, y: h/2)
            }
            .ignoresSafeArea()
            .gesture(
                DragGesture()
                    .onChanged { value in
                        dragOffset = value.translation
                    }
                    .onEnded { _ in
                        withAnimation(.spring()) {
                            dragOffset = .zero
                        }
                    }
            )
            .onAppear {
                // Instead of a constant repeatForever CPU drain, we use a single smooth transition to a rest state.
                // It reacts primarily to user interaction (dragOffset).
                withAnimation(.easeOut(duration: 5.0)) {
                    t = 2.0
                }
            }
            
            // Texture Overlay
            #if os(macOS)
            VisualEffectView(material: .hudWindow, blendingMode: .withinWindow)
                .opacity(0.2)
                .ignoresSafeArea()
            #else
            VisualEffectView(style: .systemUltraThinMaterial)
                .opacity(0.2)
                .ignoresSafeArea()
            #endif
            
            // Noise Grain (Simulated with high-contrast overlay)
            // In a real Metal shader this would be noise() function
            Color.white.opacity(0.02)
                .blendMode(.plusLighter)
                .ignoresSafeArea()
        }
    }
}

// Polyfill for onChanges for older iOS (if needed, but assuming iOS 17+)
// Actually we used onAppear animation loop which is standard.

struct MeshGradientBackground_Previews: PreviewProvider {
    static var previews: some View {
        MeshGradientBackground()
    }
}
