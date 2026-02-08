//
//  ClothesListView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct ClothesListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.createdAt, ascending: false)],
        animation: .default)
    private var clothItems: FetchedResults<ClothingItem>
    
    @Binding var selection: ClothingItem?
    
    var body: some View {
        List(selection: $selection) {
            ForEach(clothItems) { item in
                NavigationLink(value: item) {
                    HStack(spacing: 12) {
                        // 缩略图
                        ClothingThumbnailView(item: item)
                        
                        // 信息区域
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.categoryEnum?.rawValue ?? "未分类")
                                    .font(.headline)
                                
                                if let subCategory = item.subCategory {
                                    Text("·")
                                        .foregroundColor(.secondary)
                                    Text(subCategory)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            HStack {
                                if let brand = item.brand {
                                    Text(brand)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                if !item.colors.isEmpty {
                                    Text("·")
                                        .foregroundColor(.secondary)
                                    Text(item.colorsText)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                // 穿着次数标记
                                if item.wearCount > 0 {
                                    HStack(spacing: 2) {
                                        Image(systemName: "figure.walk")
                                            .font(.caption2)
                                        Text("\(item.wearCount)")
                                            .font(.caption2)
                                    }
                                    .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .onDelete(perform: deleteItems)
        }
        .navigationTitle("衣橱")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: addItem) {
                    Label("添加衣服", systemImage: "plus")
                }
            }
        }
    }
    
    // MARK: - 添加衣服（选择图片）
    
    private func addItem() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.jpeg, .png, .heic]
        panel.message = "选择一张衣服图片"
        panel.prompt = "添加"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                // 保存图片到 Application Support
                guard let imagePath = ImageManager.shared.saveImage(from: url) else {
                    print("图片保存失败")
                    return
                }
                
                // 创建 ClothingItem
                let newItem = ClothingItem.create(in: viewContext)
                newItem.imagePath = imagePath
                newItem.category = "top" // 默认类别
                
                // 保存到 Core Data
                do {
                    try viewContext.save()
                    selection = newItem
                } catch {
                    print("保存失败: \(error)")
                    // 删除已保存的图片
                    ImageManager.shared.deleteImage(relativePath: imagePath)
                }
            }
        }
    }
    
    // MARK: - 删除衣服
    
    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            offsets.map { clothItems[$0] }.forEach { item in
                // 删除关联的图片
                if let imagePath = item.imagePath {
                    ImageManager.shared.deleteImage(relativePath: imagePath)
                }
                viewContext.delete(item)
            }
            
            do {
                try viewContext.save()
            } catch {
                print("删除失败: \(error)")
            }
        }
    }
}

// MARK: - 缩略图视图

struct ClothingThumbnailView: View {
    let item: ClothingItem
    
    var body: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                // 占位图
                Image(systemName: "tshirt")
                    .font(.title2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: 50, height: 50)
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(8)
        .clipped()
    }
}
