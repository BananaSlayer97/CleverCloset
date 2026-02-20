//
//  AddClothingComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - 识别状态视图
struct RecognitionStatusView: View {
    let isRecognizing: Bool
    let statusMessage: String
    let error: String?
    var suggestion: String? = nil
    let onRetry: () -> Void
    var onTryAI: (() -> Void)? = nil
    
    var body: some View {
        VStack(spacing: 8) {
            if isRecognizing {
                HStack(spacing: 12) {
                    ProgressView().scaleEffect(0.8)
                    Text(statusMessage).font(AppFonts.body()).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity).padding().background(AppColors.primary.opacity(0.1)).cornerRadius(12)
            } else if let error = error {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle").foregroundColor(.orange)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("识别失败").font(AppFonts.headline())
                        Text(error).font(AppFonts.caption()).foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("重试", action: onRetry).buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding().background(Color.orange.opacity(0.1)).cornerRadius(12)
            } else if let suggestion = suggestion {
                HStack(spacing: 12) {
                    Image(systemName: "lightbulb.fill").foregroundColor(.yellow)
                    Text(suggestion).font(AppFonts.caption()).foregroundColor(.secondary)
                    Spacer()
                    Button("试试 AI", action: { onTryAI?() }).buttonStyle(.bordered).controlSize(.small)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(10).background(Color.yellow.opacity(0.1)).cornerRadius(12)
            }
        }
    }
}

// MARK: - 图片选择与处理区域
struct ImagePickerSection: View {
    @Binding var selectedImage: PlatformImage?
    @Binding var originalImage: PlatformImage?
    var isRecognizing: Bool
    var onPickImage: () -> Void
    var onRetryRecognition: () -> Void
    var onLocalRecognition: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            Text("选择图片").font(AppFonts.headline()).frame(maxWidth: .infinity, alignment: .leading)
            
            if let image = selectedImage {
                imagePreview(image)
            } else {
                placeholderView
            }
        }
    }
    
    @ViewBuilder
    private func imagePreview(_ image: PlatformImage) -> some View {
        ZStack {
            Image(platformImage: image).resizable().aspectRatio(contentMode: .fit).frame(maxHeight: 200)
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.3), lineWidth: 1))
        }
        
        HStack {
            Button("重新选择", action: onPickImage).buttonStyle(.bordered)
            if !isRecognizing {
                Button("AI 识别", action: onRetryRecognition).buttonStyle(.bordered)
                Button("本地识别", action: onLocalRecognition).buttonStyle(.bordered)
            }
        }
    }
    
    private var placeholderView: some View {
        Button(action: onPickImage) {
            VStack(spacing: 12) {
                Image(systemName: "photo.badge.plus").font(.system(size: 48)).foregroundColor(.secondary)
                Text("点击选择图片").font(AppFonts.headline()).foregroundColor(.secondary)
                Text("支持 JPG、PNG 格式").font(AppFonts.caption()).foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity).frame(height: 200).background(Color.secondary.opacity(0.1)).cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(style: StrokeStyle(lineWidth: 2, dash: [8])).foregroundColor(.secondary.opacity(0.3)))
        }
        .buttonStyle(.plain)
    }
}
