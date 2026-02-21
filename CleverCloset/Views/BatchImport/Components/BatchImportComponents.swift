//
//  BatchImportComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - 单个图片卡片
struct BatchItemCard: View {
    let item: BatchImportItem
    var onEdit: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 图片区域
            ZStack {
                Image(platformImage: item.processedImage ?? item.originalImage)
                    .resizable().aspectRatio(contentMode: .fill)
                    .frame(height: 160).clipped()
                
                // 状态遮罩
                switch item.status {
                case .pending:
                    Color.black.opacity(0.3)
                    ProgressView().controlSize(.small).tint(.white)
                case .processing:
                    Color.black.opacity(0.3)
                    ProgressView().controlSize(.small).tint(.white)
                case .failed(let error):
                    Color.red.opacity(0.3)
                    VStack {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.white)
                        let msg = error
                        Text(msg.count > 20 ? String(msg.prefix(20)) + "..." : msg)
                            .font(.caption).multilineTextAlignment(.center).foregroundColor(.white).padding(4)
                        
                        Button(action: onEdit) {
                            HStack {
                                Image(systemName: "pencil.circle")
                                Text("手动修正")
                            }
                            .font(.caption).padding(4).background(.white).foregroundColor(.red).cornerRadius(4)
                        }
                    }
                case .success:
                    VStack {
                        HStack {
                            Spacer()
                            Button(action: onEdit) {
                                Image(systemName: "pencil").foregroundColor(.white).padding(6)
                                    .background(Circle().fill(Color.blue))
                            }
                            
                            if item.processedImage != nil {
                                Image(systemName: "wand.and.stars").foregroundColor(.white).padding(6)
                                    .background(Circle().fill(Color.purple))
                            }
                        }
                        Spacer()
                    }.padding(4)
                }
            }
            
            // 信息区域
            VStack(alignment: .leading, spacing: 2) {
                if let result = item.result {
                    HStack {
                        Text(result.subCategory).font(.headline)
                        Spacer()
                        // 来源图标
                        Image(systemName: result.description == "本地 Vision 识别结果" ? "eye.fill" : "sparkles")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text(result.category).font(.caption).padding(.horizontal, 6).padding(.vertical, 2).background(Color.blue.opacity(0.1)).cornerRadius(4)
                        if let brand = result.brand {
                            Text(brand).font(.caption).padding(.horizontal, 6).padding(.vertical, 2).background(Color.orange.opacity(0.1)).cornerRadius(4)
                        }
                    }
                    if let colors = result.colors, !colors.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(result.colors ?? [], id: \.self) { color in
                                    Circle().fill(Color(hex: color)).frame(width: 12, height: 12).overlay(Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                                }
                            }
                        }
                    }
                } else {
                    Text("等待处理...").font(.caption).foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                }
            }
            .padding(8).background(AppColors.cardBackground)
        }
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
        .shadow(radius: 2)
    }
}

// MARK: - Helper Extension

extension NSItemProvider {
    func loadURL() async -> URL? {
        return await withCheckedContinuation { continuation in
            if hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        continuation.resume(returning: url)
                    } else if let url = item as? URL {
                        continuation.resume(returning: url)
                    } else {
                        continuation.resume(returning: nil)
                    }
                }
            } else {
                continuation.resume(returning: nil)
            }
        }
    }
}

struct IdentifiableUUID: Identifiable {
    let uuid: UUID
    var id: UUID { uuid }
}
