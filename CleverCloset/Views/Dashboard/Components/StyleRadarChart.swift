//
//  StyleRadarChart.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

struct StyleRadarChart: View {
    let data: [StylePoint]
    
    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = min(geometry.size.width, geometry.size.height) / 2 * 0.8
            
            ZStack {
                ForEach(1...4, id: \.self) { i in
                    radarPolygonPath(center: center, radius: radius * CGFloat(i) / 4, sides: data.count)
                        .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
                }
                
                ForEach(0..<data.count, id: \.self) { i in
                    let angle = angleForIndex(i, total: data.count)
                    Path { path in
                        path.move(to: center)
                        path.addLine(to: pointOnCircle(center: center, radius: radius, angle: angle))
                    }
                    .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
                    
                    Text(data[i].dimension.rawValue)
                        .font(AppFonts.caption(10))
                        .foregroundColor(.secondary)
                        .position(pointOnCircle(center: center, radius: radius + 15, angle: angle))
                }
                
                radarPath(radius: radius, data: data, center: center)
                    .fill(AppColors.primary.opacity(0.2))
                
                radarPath(radius: radius, data: data, center: center)
                    .stroke(AppColors.primary, lineWidth: 2)
                
                ForEach(0..<data.count, id: \.self) { i in
                    let angle = angleForIndex(i, total: data.count)
                    let pointRadius = radius * CGFloat(data[i].value / 100)
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 6, height: 6)
                        .position(pointOnCircle(center: center, radius: pointRadius, angle: angle))
                }
            }
        }
    }
    
    private func angleForIndex(_ index: Int, total: Int) -> Double {
        return Double(index) * 2.0 * .pi / Double(total) - .pi / 2
    }
    
    private func pointOnCircle(center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        return CGPoint(
            x: center.x + radius * CGFloat(Foundation.cos(angle)),
            y: center.y + radius * CGFloat(Foundation.sin(angle))
        )
    }
    
    private func radarPolygonPath(center: CGPoint, radius: CGFloat, sides: Int) -> Path {
        var path = Path()
        for i in 0..<sides {
            let angle = angleForIndex(i, total: sides)
            let point = pointOnCircle(center: center, radius: radius, angle: angle)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
    
    private func radarPath(radius: CGFloat, data: [StylePoint], center: CGPoint) -> Path {
        var path = Path()
        for i in 0..<data.count {
            let angle = angleForIndex(i, total: data.count)
            let pointRadius = radius * CGFloat(data[i].value / 100)
            let point = pointOnCircle(center: center, radius: pointRadius, angle: angle)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}
