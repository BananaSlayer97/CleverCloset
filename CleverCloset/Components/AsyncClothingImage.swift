//
//  AsyncClothingImage.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// 异步加载衣物图片的组件
/// 自动处理加载状态、缓存和占位符
struct AsyncClothingImage: View {
    let relativePath: String?
    var size: CGSize = CGSize(width: 60, height: 60)
    var cornerRadius: CGFloat = 14
    var showPlaceholder: Bool = true
    
    @State private var image: PlatformImage? = nil
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let image = image {
                Image(platformImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if isLoading && showPlaceholder {
                SkeletonView()
            } else {
                placeholderView
            }
        }
        .frame(width: size.width, height: size.height)
        .cornerRadius(cornerRadius)
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.3), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .task {
            await loadImage()
        }
    }
    
    private var placeholderView: some View {
        ZStack {
            LinearGradient(
                colors: [AppColors.primary.opacity(0.5), AppColors.secondary.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "tshirt.fill")
                .font(.title2)
                .foregroundColor(.white)
        }
    }
    
    private func loadImage() async {
        guard let path = relativePath, !path.isEmpty else {
            isLoading = false
            return
        }
        
        // 使用 Actor 的异步加载（带缓存）
        let loadedImage = await ImageManager.shared.loadImageAsync(relativePath: path)
        
        await MainActor.run {
            self.image = loadedImage
            self.isLoading = false
        }
    }
}

// MARK: - 便捷初始化器

extension AsyncClothingImage {
    /// 从 ClothingItem 创建
    init(item: ClothingItem, size: CGSize = CGSize(width: 60, height: 60)) {
        self.relativePath = item.imagePath
        self.size = size
        self.cornerRadius = 14
        self.showPlaceholder = true
    }
    
    /// 小尺寸缩略图
    static func thumbnail(path: String?) -> AsyncClothingImage {
        AsyncClothingImage(relativePath: path, size: CGSize(width: 50, height: 50), cornerRadius: 10)
    }
    
    /// 大尺寸预览
    static func preview(path: String?) -> AsyncClothingImage {
        AsyncClothingImage(relativePath: path, size: CGSize(width: 200, height: 200), cornerRadius: 20)
    }
}

#Preview {
    HStack {
        AsyncClothingImage(relativePath: nil)
        AsyncClothingImage(relativePath: "non_existent.jpg")
    }
    .padding()
}
