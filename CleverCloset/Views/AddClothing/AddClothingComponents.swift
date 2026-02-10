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

// MARK: - AI 识别状态视图
struct AIRecognitionStatusView: View {
    let isRecognizing: Bool
    let error: String?
    let onRetry: () -> Void
    
    var body: some View {
        Group {
            if isRecognizing {
                HStack(spacing: 12) {
                    ProgressView().scaleEffect(0.8)
                    Text("AI 正在识别中...").font(AppFonts.body()).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity).padding().background(AppColors.primary.opacity(0.1)).cornerRadius(12)
            } else if let error = error {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle").foregroundColor(.orange)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AI 识别失败").font(AppFonts.headline())
                        Text(error).font(AppFonts.caption()).foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("重试", action: onRetry).buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding().background(Color.orange.opacity(0.1)).cornerRadius(12)
            }
        }
    }
}

// MARK: - 图片选择与处理区域
struct ImagePickerSection: View {
    @Binding var selectedImage: PlatformImage?
    @Binding var originalImage: PlatformImage?
    @Binding var isRemovingBackground: Bool
    var isRecognizing: Bool
    var onPickImage: () -> Void
    var onRetryRecognition: () -> Void
    var onRemoveBackground: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            Text("选择图片").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            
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
            if !isRemovingBackground && originalImage != nil && selectedImage != originalImage {
                RoundedRectangle(cornerRadius: 12).fill(AppColors.cardBackground).frame(maxHeight: 200)
            }
            
            Image(platformImage: image).resizable().aspectRatio(contentMode: .fit).frame(maxHeight: 200)
                .cornerRadius(12).shadow(radius: (originalImage != nil && selectedImage != originalImage) ? 4 : 0, y: 2)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.3), lineWidth: 1))
            
            if isRemovingBackground {
                ZStack { Color.black.opacity(0.3).cornerRadius(12); ProgressView().controlSize(.large) }.frame(maxHeight: 200)
            }
        }
        
        HStack {
            Button("重新选择", action: onPickImage).buttonStyle(.bordered).disabled(isRemovingBackground)
            if !isRecognizing {
                Button("重新识别", action: onRetryRecognition).buttonStyle(.bordered).disabled(isRemovingBackground)
            }
            
        #if os(macOS)
        if #available(macOS 14.0, *) {
            bgRemovalButton
        }
        #endif
    }
}

#if os(macOS)
    @available(macOS 14.0, *)
    private var bgRemovalButton: some View {
        Group {
            if originalImage != nil && selectedImage != originalImage {
                Button(action: { selectedImage = originalImage }) {
                    Label("恢复原图", systemImage: "arrow.uturn.backward")
                }.buttonStyle(.bordered)
            } else {
                Button(action: onRemoveBackground) {
                    Label("一键去背", systemImage: "scissors")
                }.buttonStyle(.borderedProminent).tint(.purple)
            }
        }.disabled(isRemovingBackground)
    }
    #endif
    
    private var placeholderView: some View {
        Button(action: onPickImage) {
            VStack(spacing: 12) {
                Image(systemName: "photo.badge.plus").font(.system(size: 48)).foregroundColor(.secondary)
                Text("点击选择图片").font(.headline).foregroundColor(.secondary)
                Text("支持 JPG、PNG 格式").font(.caption).foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity).frame(height: 200).background(Color.secondary.opacity(0.1)).cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(style: StrokeStyle(lineWidth: 2, dash: [8])).foregroundColor(.secondary.opacity(0.3)))
        }
        .buttonStyle(.plain)
    }
}
