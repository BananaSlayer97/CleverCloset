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
    @State private var isExporting = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("风格护照")
                        .font(AppFonts.headline(24))
                    Text("STYLE PASSPORT")
                        .font(AppFonts.mono(12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(32)
            
            // Passport Card
            ZStack {
                // Background Structure
                RoundedRectangle(cornerRadius: 32)
                    .fill(AppColors.surfaceBackground)
                    .shadow(color: .black.opacity(0.1), radius: 40, x: 0, y: 20)
                
                VStack(spacing: 24) {
                    // Top Section: Portrait & Identity
                    HStack(spacing: 24) {
                        // "Photo" Area
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.primary.opacity(0.05))
                                .frame(width: 100, height: 120)
                            
                            Image(systemName: "person.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.secondary.opacity(0.5))
                                
                            // Watermark effect
                            Text("VERIFIED")
                                .font(AppFonts.mono(10))
                                .padding(4)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .rotationEffect(.degrees(-15))
                                .offset(x: 20, y: 30)
                        }
                        
                        VStack(alignment: .leading, spacing: 12) {
                            passportField(label: "NAME", value: PlatformUser.fullName)
                            passportField(label: "ISSUED BY", value: "CLEVER CLOSET AI")
                            passportField(label: "PRIMARY STYLE", value: dna.max(by: { $0.value < $1.value })?.dimension.rawValue.uppercased() ?? "UNKNOWN")
                        }
                        Spacer()
                    }
                    
                    Divider().opacity(0.1)
                    
                    // Middle Section: Style Radar & Summary
                    HStack(spacing: 30) {
                        StyleRadarChart(data: dna)
                            .frame(width: 140, height: 140)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("DNA SUMMARY")
                                .font(AppFonts.mono(10))
                                .foregroundColor(.secondary)
                            Text(summary)
                                .font(AppFonts.body(14))
                                .italic()
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    
                    // Bottom Section: Signature Items
                    VStack(alignment: .leading, spacing: 12) {
                        Text("SIGNATURE ITEMS")
                            .font(AppFonts.mono(10))
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 12) {
                            ForEach(topItems.prefix(4)) { item in
                                ClothingThumbnailView(item: item)
                                    .frame(width: 50, height: 50)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.1), lineWidth: 1))
                            }
                        }
                    }
                    
                    Spacer()
                    
                    // Footer
                    HStack {
                        Image(systemName: "barcode")
                            .font(.system(size: 30))
                        Spacer()
                        Text("CLEVERCLOSET V2.0 🧬 GENETIC FASHION")
                            .font(AppFonts.mono(9))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(32)
            }
            .frame(width: 440, height: 620)
            .padding(.bottom, 40)
            
            // Interaction Bar
            HStack(spacing: 20) {
                Button(action: exportPassport) {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("分享护照 (PNG)")
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(AppColors.primary)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
                .ccHoverEffect()
                
                Button(action: { /* Save to Photos/Files */ }) {
                    Image(systemName: "arrow.down.doc")
                        .padding(12)
                        .background(Color.primary.opacity(0.05))
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 32)
        }
        .frame(width: 600)
        .liquidGlassBackground(radius: 40)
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
