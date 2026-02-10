//
//  ParticleSystem.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import Combine

struct Particle: Identifiable {
    let id = UUID()
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var opacity: Double
    var color: Color
    var scale: Double
    var rotation: Double
}

@MainActor
class ParticleViewModel: ObservableObject {
    @Published var particles: [Particle] = []
    private var timer: Timer?
    
    let colors: [Color] = [
        Color(hex: "6C5CE7"), Color(hex: "00CEC9"), Color(hex: "FD79A8"),
        Color(hex: "FDCB6E"), Color(hex: "55EFC4"), Color(hex: "74B9FF")
    ]
    
    func emit(at point: CGPoint, count: Int = 30) {
        for _ in 0..<count {
            let angle = Double.random(in: 0...(.pi * 2))
            let speed = Double.random(in: 2...8)
            let particle = Particle(
                x: point.x,
                y: point.y,
                vx: cos(angle) * speed,
                vy: sin(angle) * speed,
                opacity: 1.0,
                color: colors.randomElement() ?? .purple,
                scale: Double.random(in: 0.5...1.5),
                rotation: Double.random(in: 0...360)
            )
            particles.append(particle)
        }
        
        if timer == nil {
            startTimer()
        }
    }
    
    private func startTimer() {
        let timer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.update()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
    
    private func update() {
        var newParticles: [Particle] = []
        for var p in particles {
            p.x += p.vx
            p.y += p.vy
            p.vy += 0.1 // Gravity
            p.opacity -= 0.015
            p.rotation += 2
            
            if p.opacity > 0 {
                newParticles.append(p)
            }
        }
        particles = newParticles
        
        if particles.isEmpty {
            timer?.invalidate()
            timer = nil
        }
    }
}

struct ParticleEffectOverlay: View {
    @ObservedObject var viewModel: ParticleViewModel
    
    var body: some View {
        Canvas { context, size in
            for particle in viewModel.particles {
                var innerCtx = context
                innerCtx.opacity = particle.opacity
                innerCtx.translateBy(x: particle.x, y: particle.y)
                innerCtx.rotate(by: .degrees(particle.rotation))
                
                let rect = CGRect(x: -4, y: -4, width: 8, height: 8)
                innerCtx.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(particle.color))
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
