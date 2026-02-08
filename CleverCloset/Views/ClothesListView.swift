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
        Group {
            if clothItems.isEmpty {
                EmptyStateView(
                    icon: "tshirt.fill",
                    title: "衣橱是空的",
                    description: "添加你的第一件衣服,开始管理你的衣橱",
                    actionTitle: "添加衣服",
                    action: addItem
                )
            } else {
                List(selection: $selection) {
                    ForEach(clothItems) { item in
                        NavigationLink(value: item) {
                            EnhancedClothingRow(item: item)
                        }
                    }
                    .onDelete(perform: deleteItems)
                }
            }
        }
        .navigationTitle("衣橱")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: addItem) {
                    Label("添加衣服", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primary)
            }
        }
    }
    
    // MARK: - 添加衣服
    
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
                guard let imagePath = ImageManager.shared.saveImage(from: url) else {
                    print("图片保存失败")
                    return
                }
                
                let newItem = ClothingItem.create(in: viewContext)
                newItem.imagePath = imagePath
                newItem.category = "top"
                
                do {
                    try viewContext.save()
                    withAnimation(AppAnimations.spring) {
                        selection = newItem
                    }
                } catch {
                    print("保存失败: \(error)")
                    ImageManager.shared.deleteImage(relativePath: imagePath)
                }
            }
        }
    }
    
    // MARK: - 删除
    
    private func deleteItems(offsets: IndexSet) {
        withAnimation(AppAnimations.smooth) {
            offsets.map { clothItems[$0] }.forEach { item in
                if let imagePath = item.imagePath {
                    ImageManager.shared.deleteImage(relativePath: imagePath)
                }
                viewContext.delete(item)
            }
            try? viewContext.save()
        }
    }
}

// MARK: - 增强版衣物行

struct EnhancedClothingRow: View {
    let item: ClothingItem
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 14) {
            // 缩略图
            ClothingThumbnailView(item: item)
            
            // 信息区域
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(item.categoryEnum?.rawValue ?? "未分类")
                        .font(AppFonts.headline())
                    
                    if let subCategory = item.subCategory {
                        Text("·")
                            .foregroundColor(.secondary)
                        Text(subCategory)
                            .font(AppFonts.body())
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: 8) {
                    if let brand = item.brand {
                        Label(brand, systemImage: "tag")
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                    }
                    
                    if !item.colors.isEmpty {
                        HStack(spacing: 2) {
                            ForEach(item.colors.prefix(3), id: \.self) { colorId in
                                Circle()
                                    .fill(colorForId(colorId))
                                    .frame(width: 10, height: 10)
                            }
                            if item.colors.count > 3 {
                                Text("+\(item.colors.count - 3)")
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    // 穿着次数
                    if item.wearCount > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                            Text("\(item.wearCount)")
                                .font(AppFonts.caption())
                        }
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.15))
                        .cornerRadius(10)
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .background(isHovered ? Color.primary.opacity(0.03) : Color.clear)
        .cornerRadius(8)
        .onHover { hovering in
            withAnimation(AppAnimations.quick) {
                isHovered = hovering
            }
        }
    }
    
    private func colorForId(_ id: String) -> Color {
        switch id {
        case "black": return .black
        case "white": return .white
        case "gray": return .gray
        case "red": return .red
        case "orange": return .orange
        case "yellow": return .yellow
        case "green": return .green
        case "blue": return .blue
        case "purple": return .purple
        case "pink": return .pink
        case "brown": return .brown
        case "beige": return Color(hex: "F5F5DC")
        case "navy": return Color(hex: "000080")
        default: return .gray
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
                Image(systemName: "tshirt")
                    .font(.title2)
                    .foregroundStyle(AppColors.gradientPrimary)
            }
        }
        .frame(width: 54, height: 54)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }
}
