//
//  GlassEffectContainer.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI

/// A container that groups multiple glass elements with consistent spacing and styling.
/// Use this to wrap sections of the dashboard to create visual groups.
struct GlassEffectContainer<Content: View>: View {
    let spacing: CGFloat
    let content: () -> Content
    
    init(spacing: CGFloat = 16, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }
    
    var body: some View {
        VStack(spacing: spacing) {
            content()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.ultraThinMaterial)
                .opacity(0.3) // Outer container is more subtle
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}
