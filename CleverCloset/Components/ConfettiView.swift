//
//  ConfettiView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let color: Color
    let shape: AnyView
    var x: CGFloat
    var y: CGFloat
    var rotation: Double
    var scale: CGFloat
    var opacity: Double
}

/// 庆祝动效 (Confetti) 视图
struct ConfettiView: View {
    @Binding var isPresented: Bool
    @State private var particles: [ConfettiParticle] = []
    
    private let colors: [Color] = [.red, .blue, .green, .yellow, .pink, .purple, .orange]
    private let shapes: [AnyView] = [
        AnyView(Rectangle().frame(width: 8, height: 8)),
        AnyView(Circle().frame(width: 8, height: 8)),
        AnyView(Capsule().frame(width: 10, height: 4))
    ]
    
    var body: some View {
        ZStack {
            if isPresented {
                ForEach(particles) { particle in
                    particle.shape
                        .foregroundColor(particle.color)
                        .scaleEffect(particle.scale)
                        .rotationEffect(.degrees(particle.rotation))
                        .offset(x: particle.x, y: particle.y)
                        .opacity(particle.opacity)
                }
            }
        }
        .onAppear {
            if isPresented {
                triggerParticles()
            }
        }
        .onChange(of: isPresented) { _, newValue in
            if newValue {
                triggerParticles()
            }
        }
    }
    
    private func triggerParticles() {
        particles = (0..<60).map { _ in
            ConfettiParticle(
                color: colors.randomElement() ?? .blue,
                shape: shapes.randomElement() ?? AnyView(Circle()),
                x: 0,
                y: 0,
                rotation: Double.random(in: 0...360),
                scale: CGFloat.random(in: 0.5...1.5),
                opacity: 1.0
            )
        }
        
        for i in 0..<particles.count {
            let angle = Double.random(in: -70...(-110)) * .pi / 180
            let velocity = Double.random(in: 10...30)
            let dx = cos(angle) * velocity
            let dy = sin(angle) * velocity
            
            withAnimation(.easeOut(duration: 2.0)) {
                particles[i].x += dx * 20
                particles[i].y += dy * 20
                particles[i].rotation += Double.random(in: 180...720)
                particles[i].opacity = 0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            isPresented = false
        }
    }
}

extension View {
    /// 为视图添加庆祝纸屑覆盖层
    func confettiOverlay(isPresented: Binding<Bool>) -> some View {
        ZStack {
            self
            ConfettiView(isPresented: isPresented)
                .allowsHitTesting(false)
        }
    }
}
