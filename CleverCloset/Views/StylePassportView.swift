//
//  StylePassportView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct StylePassportView: View {
    let dna: [StylePoint]
    let topItems: [ClothingItem]
    let summary: String
    
    @Environment(\.dismiss) private var dismiss
    // MARK: - Motion State
    @State private var rotation: CGSize = .zero
    @State private var shimmerOffset: CGFloat = -200
    
    // Ideal dimensions for scaling reference
    private let nominalWidth: CGFloat = 440
    private let nominalHeight: CGFloat = 580
    
    var body: some View {
        GeometryReader { geometry in
            // Calculate scale factor relative to screen size (with some padding)
            let horizontalScale = (geometry.size.width - 40) / nominalWidth
            let verticalScale = (geometry.size.height - 180) / nominalHeight
            let scaleFactor = min(min(horizontalScale, verticalScale), 1.2) // Cap at 1.2 for large screens
            
            ZStack {
                // Darken background to focus on passport
                Color.black.opacity(0.6).ignoresSafeArea()
                    .onTapGesture { dismiss() }
                
                VStack(spacing: 0) {
                    // Header
                    headerView
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .opacity(scaleFactor > 0.5 ? 1 : 0) // Hide if too cramped
                    
                    Spacer()
                    
                    // 3D PASSPORT CARD
                    ZStack {
                        // 1. Card Body
                        RoundedRectangle(cornerRadius: 32 * scaleFactor)
                            .fill(
                                LinearGradient(colors: [Color(hex: "FDFBF9"), Color(hex: "F4F1EE")], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .shadow(color: .black.opacity(0.3), radius: 30 * scaleFactor, x: 0, y: 15 * scaleFactor)
                        
                        // 2. Content
                        VStack(spacing: 8 * scaleFactor) {
                            // Top: Identity
                            HStack(spacing: 24 * scaleFactor) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16 * scaleFactor)
                                        .fill(Color.gray.opacity(0.1))
                                        .frame(width: 100 * scaleFactor, height: 120 * scaleFactor)
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 40 * scaleFactor))
                                        .foregroundColor(.gray)
                                    
                                    // Holographic Verified Stamp
                                    Text(L10n.StylePassport.verified)
                                        .font(AppFonts.mono(10 * scaleFactor).weight(.black))
                                        .padding(.horizontal, 8 * scaleFactor)
                                        .padding(.vertical, 4 * scaleFactor)
                                        .background(
                                            ZStack {
                                                Capsule().fill(Color.blue)
                                                Capsule().stroke(Color.white.opacity(0.5), lineWidth: 1)
                                            }
                                        )
                                        .foregroundColor(.white)
                                        .rotationEffect(.degrees(-15))
                                        .offset(x: 20 * scaleFactor, y: 30 * scaleFactor)
                                        .shadow(color: .blue.opacity(0.5), radius: 8 * scaleFactor, x: 0, y: 0)
                                }
                                
                                VStack(alignment: .leading, spacing: 8 * scaleFactor) {
                                    passportField(label: L10n.StylePassport.name, value: PlatformUser.fullName, scale: scaleFactor)
                                    passportField(label: L10n.StylePassport.issuedBy, value: L10n.StylePassport.issuedByAI, scale: scaleFactor)
                                    let primaryStyle = dna.max(by: { $0.value < $1.value })?.dimension.displayName.uppercased() ?? L10n.StylePassport.unknown
                                    passportField(label: L10n.StylePassport.primaryStyle, value: primaryStyle, scale: scaleFactor)
                                }
                                Spacer()
                            }
                            
                            Divider().opacity(0.1)
                            
                            // Middle: Radar
                            HStack(spacing: 20 * scaleFactor) {
                                StyleRadarChart(data: dna)
                                    .frame(width: 140 * scaleFactor, height: 140 * scaleFactor)
                                    .grayscale(0.2)
                                
                                VStack(alignment: .leading, spacing: 8 * scaleFactor) {
                                    Text(L10n.StylePassport.dnaSummary)
                                        .font(AppFonts.mono(10 * scaleFactor))
                                        .foregroundColor(.secondary)
                                    Text(summary)
                                        .font(AppFonts.body(14 * scaleFactor))
                                        .italic()
                                        .foregroundColor(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            
                            // Bottom: Signature
                            VStack(alignment: .leading, spacing: 8 * scaleFactor) {
                                Text(L10n.StylePassport.signatureItems)
                                    .font(AppFonts.mono(10 * scaleFactor))
                                    .foregroundColor(.secondary)
                                
                                HStack(spacing: 12 * scaleFactor) {
                                    ForEach(topItems.prefix(4)) { item in
                                        ClothingThumbnailView(item: item)
                                            .frame(width: 50 * scaleFactor, height: 50 * scaleFactor)
                                            .clipShape(RoundedRectangle(cornerRadius: 10 * scaleFactor))
                                    }
                                }
                            }
                            
                            Spacer()
                            
                            // Footer Barcode
                            HStack {
                                Image(systemName: "barcode")
                                    .font(.system(size: 30 * scaleFactor))
                                    .opacity(0.7)
                                Spacer()
                                Text(L10n.StylePassport.footer)
                                    .font(AppFonts.mono(9 * scaleFactor))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(16 * scaleFactor)
                        
                        // 3. Holographic / Foil Overlay
                        RoundedRectangle(cornerRadius: 32 * scaleFactor)
                            .fill(
                                LinearGradient(
                                    colors: [.clear, .white.opacity(0.2), .clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .rotationEffect(.degrees(45))
                            .offset(x: shimmerOffset * scaleFactor)
                            .mask(RoundedRectangle(cornerRadius: 32 * scaleFactor))
                            .allowsHitTesting(false)
                        
                        // 4. Specular Highlight (Gloss)
                        RoundedRectangle(cornerRadius: 32 * scaleFactor)
                            .fill(
                                LinearGradient(
                                    colors: [.white.opacity(0.4), .clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottom
                                )
                            )
                            .opacity(0.3)
                            .allowsHitTesting(false)
                    }
                    .frame(width: nominalWidth * scaleFactor, height: nominalHeight * scaleFactor)
                    .rotation3DEffect(
                        .degrees(Double(rotation.width / 10)),
                        axis: (x: 0, y: 1, z: 0)
                    )
                    .rotation3DEffect(
                        .degrees(Double(-rotation.height / 10)),
                        axis: (x: 1, y: 0, z: 0)
                    )
                    .shadow(
                        color: .black.opacity(0.2),
                        radius: 20 * scaleFactor,
                        x: rotation.width,
                        y: rotation.height
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let dx = value.location.x - (nominalWidth * scaleFactor)/2
                                let dy = value.location.y - (nominalHeight * scaleFactor)/2
                                withAnimation(.interactiveSpring(response: 0.2)) {
                                    rotation = CGSize(width: dx / 10, height: dy / 10)
                                }
                            }
                            .onEnded { _ in
                                withAnimation(.spring(bounce: 0.4)) {
                                    rotation = .zero
                                }
                            }
                    )
                    .onAppear {
                        withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                            shimmerOffset = 200
                        }
                    }
                    
                    Spacer()
                    
                    // Action Buttons
                    exportButton
                        .padding(.bottom, 20)
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.StylePassport.title)
                    .font(AppFonts.headline(24))
                    .foregroundColor(.white)
                Text(L10n.StylePassport.titleEn)
                    .font(AppFonts.mono(12))
                    .foregroundColor(.white.opacity(0.7))
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
            }
            .buttonStyle(.plain)
        }
    }
    
    private var exportButton: some View {
        Button(action: exportPassport) {
            HStack {
                Image(systemName: "square.and.arrow.up")
                Text(L10n.StylePassport.share)
                    .font(AppFonts.headline(14))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Material.ultraThinMaterial)
            .cornerRadius(30)
            .overlay(Capsule().stroke(Color.white.opacity(0.2)))
        }
        .buttonStyle(.plain)
    }
    
    private func passportField(label: String, value: String, scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2 * scale) {
            Text(label)
                .font(AppFonts.mono(9 * scale))
                .foregroundColor(.secondary)
            Text(value)
                .font(AppFonts.headline(16 * scale))
                .foregroundColor(.primary)
        }
    }
    
    private func exportPassport() {
        // Export with fixed nominal scale to ensure consistent image quality
        let exportView = StylePassportView(dna: dna, topItems: topItems, summary: summary)
            .frame(width: nominalWidth, height: nominalHeight + 100) // Ensure enough space
        
        ExportService.shared.exportToPNG(view: exportView, fileName: "CleverCloset_StylePassport_\(PlatformUser.fullName).png")
    }
}
