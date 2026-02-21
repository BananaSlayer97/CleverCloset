//
//  EditBatchItemView.swift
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

struct EditBatchItemView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var service = BatchAddingService.shared
    let itemID: UUID
    
    @State private var category: String = "top"
    @State private var subCategory: String = ""
    @State private var brand: String = ""
    @State private var season: [String] = []
    @State private var colors: [String] = []
    @State private var materials: [String] = []
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("编辑识别结果")
                    .font(.headline)
                Spacer()
                Button("完成") {
                    saveChanges()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(.ultraThinMaterial)
            
            if let index = service.items.firstIndex(where: { $0.id == itemID }) {
                let item = service.items[index]
                
                ScrollView {
                    VStack(spacing: 24) {
                        // 图片
                        Image(platformImage: item.processedImage ?? item.originalImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 200)
                            .cornerRadius(12)
                            .shadow(radius: 5)
                        
                        VStack(spacing: 16) {
                            // 类别
                            Picker("类别", selection: $category) {
                                ForEach(ClothingCategory.allCases, id: \.identifier) { cat in
                                    Text(cat.rawValue).tag(cat.identifier)
                                }
                            }
                            
                            // 子类别
                            TextField("子类别 (如: 卫衣)", text: $subCategory)
                                .textFieldStyle(.roundedBorder)
                            
                            // 品牌
                            TextField("品牌", text: $brand)
                                .textFieldStyle(.roundedBorder)
                            
                            Divider()
                            
                            // 季节 (多选简化版)
                            VStack(alignment: .leading) {
                                Text("季节")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                HStack {
                                    ForEach(Season.allCases, id: \.identifier) { s in
                                        Toggle(s.rawValue, isOn: Binding(
                                            get: { season.contains(s.identifier) },
                                            set: { isOn in
                                                if isOn { season.append(s.identifier) }
                                                else { season.removeAll { $0 == s.identifier } }
                                            }
                                        ))
                                        .toggleStyle(.button)
                                    }
                                }
                            }
                            
                            // 颜色 (简单展示，暂不支持复杂多选，避免 UI 过于复杂)
                             VStack(alignment: .leading) {
                                Text("颜色 (仅展示)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(colors.joined(separator: ", "))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding()
                        .background(AppColors.cardBackground)
                        .cornerRadius(12)
                    }
                    .padding()
                }
                .onAppear {
                    // 初始化数据
                    if let result = item.result {
                        category = item.manualCategory ?? result.category
                        subCategory = item.manualSubCategory ?? result.subCategory
                        brand = result.brand ?? ""
                        season = result.season
                        colors = result.colors ?? []
                        materials = result.materials ?? []
                    }
                }
            } else {
                Text("未找到项目")
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: 400, height: 600)
    }
    
    private func saveChanges() {
        guard let index = service.items.firstIndex(where: { $0.id == itemID }) else { return }
        
        // 更新 manual 字段
        service.items[index].manualCategory = category
        service.items[index].manualSubCategory = subCategory
        // 注意：目前 BatchImportItem只定义了 manualCategory/Success，若要支持修改更多字段，需扩展 struct。
        // 为简化 MVP，我们主要允许修改类别和子类别。其他字段暂存。
        
        // 更新 Result (Hack 方式，实际上应该更新 manual 字段)
        // 这里我们简单地构造一个新的 Result 覆盖回去，或者扩展 BatchImportItem
        if let originalResult = service.items[index].result {
            let newResult = AIRecognitionResult(
                category: category,
                subCategory: subCategory,
                season: season,
                colors: colors,
                materials: materials,
                brand: brand.isEmpty ? nil : brand,
                style: originalResult.style,
                fit: originalResult.fit,
                occasion: originalResult.occasion,
                pattern: originalResult.pattern,
                description: originalResult.description,
                cutoutImageBase64: originalResult.cutoutImageBase64
            )
            service.items[index].result = newResult
        }
    }
}
