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
    
    @Environment(\.dismiss) private var dismiss    // MARK: - Motion State
    @State private var rotation: CGSize = .zero
    @State private var shimmerOffset: CGFloat = -200
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Darken background to focus on passport
                Color.black.opacity(0.6).ignoresSafeArea()
                    .onTapGesture { dismiss() }
                
                VStack(spacing: 0) {
                    // Header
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
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    
                    // 3D PASSPORT CARD
                    ZStack {
                        // 1. Card Body
                        RoundedRectangle(cornerRadius: 32)
                            .fill(
                                LinearGradient(colors: [Color(hex: "FDFBF9"), Color(hex: "F4F1EE")], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .shadow(color: .black.opacity(0.3), radius: 30, x: 0, y: 15)
                        
                        // 2. Content
                        VStack(spacing: 16) {
                            // Top: Identity
                            HStack(spacing: 24) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color.gray.opacity(0.1))
                                        .frame(width: 100, height: 120)
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 40))
                                        .foregroundColor(.gray)
                                    
                                    // Holographic Verified Stamp
                                    Text(L10n.StylePassport.verified)
                                        .font(AppFonts.mono(10).weight(.black))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            ZStack {
                                                Capsule().fill(Color.blue)
                                                // Shimmer bloom
                                                Capsule().stroke(Color.white.opacity(0.5), lineWidth: 1)
                                            }
                                        )
                                        .foregroundColor(.white)
                                        .rotationEffect(.degrees(-15))
                                        .offset(x: 20, y: 30)
                                        .shadow(color: .blue.opacity(0.5), radius: 8, x: 0, y: 0)
                                }
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    passportField(label: L10n.StylePassport.name, value: PlatformUser.fullName)
                                    passportField(label: L10n.StylePassport.issuedBy, value: L10n.StylePassport.issuedByAI)
                                    passportField(label: L10n.StylePassport.primaryStyle, value: dna.max(by: { $0.value < $1.value })?.dimension.displayName.uppercased() ?? L10n.StylePassport.unknown)
                                }
                                Spacer()
                            }
                            
                            Divider().opacity(0.1)
                            
                            // Middle: Radar
                            HStack(spacing: 20) {
                                StyleRadarChart(data: dna)
                                    .frame(width: 140, height: 140)
                                    .grayscale(0.2) // Editorial look
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(L10n.StylePassport.dnaSummary)
                                        .font(AppFonts.mono(10))
                                        .foregroundColor(.secondary)
                                    Text(summary)
                                        .font(AppFonts.body(14))
                                        .italic()
                                        .foregroundColor(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            
                            // Bottom: Signature
                            VStack(alignment: .leading, spacing: 8) {
                                Text(L10n.StylePassport.signatureItems)
                                    .font(AppFonts.mono(10))
                                    .foregroundColor(.secondary)
                                
                                HStack(spacing: 12) {
                                    ForEach(topItems.prefix(4)) { item in
                                        ClothingThumbnailView(item: item)
                                            .frame(width: 50, height: 50)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                            }
                            
                            Spacer()
                            
                            // Footer Barcode
                            HStack {
                                Image(systemName: "barcode")
                                    .font(.system(size: 30))
                                    .opacity(0.7)
                                Spacer()
                                Text(L10n.StylePassport.footer)
                                    .font(AppFonts.mono(9))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(20)
                        
                        // 3. Holographic / Foil Overlay
                        RoundedRectangle(cornerRadius: 32)
                            .fill(
                                LinearGradient(
                                    colors: [.clear, .white.opacity(0.2), .clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .rotationEffect(.degrees(45))
                            .offset(x: shimmerOffset)
                            .mask(RoundedRectangle(cornerRadius: 32))
                            .allowsHitTesting(false)
                        
                        // 4. Specular Highlight (Gloss)
                        RoundedRectangle(cornerRadius: 32)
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
                    .frame(width: 440, height: 620)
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
                        radius: 20,
                        x: rotation.width, // Shadow moves opposite to light
                        y: rotation.height
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let w = geometry.size.width
                                let h = geometry.size.height
                                let dx = value.location.x - w/2
                                let dy = value.location.y - h/2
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
                        // Continuous shimmer loop
                        withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                            shimmerOffset = 200
                        }
                    }
                    
                    Spacer()
                    
                    // Action Buttons with Glass
                    HStack(spacing: 20) {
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
                    .padding(.bottom, 20)
                }
            }
        }
    }
    
    private func passportField(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(AppFonts.mono(9))
                .foregroundColor(.secondary)
            Text(value)
                .font(AppFonts.headline(16))
                .foregroundColor(.primary)
        }
    }
    
    private func exportPassport() {
        let exportView = self
            .environment(\.font, AppFonts.body()) // 确保字体一致
            .frame(width: 440, height: 620)
        
        ExportService.shared.exportToPNG(view: exportView, fileName: "CleverCloset_StylePassport_\(PlatformUser.fullName).png")
    }
}
