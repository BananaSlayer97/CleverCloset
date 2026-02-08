//
//  AddClothingView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct AddClothingView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    // 图片状态
    @State private var selectedImage: NSImage?
    @State private var isShowingImagePicker = false
    
    // 表单数据
    @State private var category: ClothingCategory = .top
    @State private var subCategory: String = ""
    @State private var brand: String = ""
    @State private var selectedSeasons: Set<String> = []
    @State private var selectedColors: Set<String> = []
    @State private var selectedMaterials: Set<String> = []
    @State private var price: String = ""
    
    // 保存状态
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            HStack {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                
                Spacer()
                
                Text("添加衣服")
                    .font(.headline)
                
                Spacer()
                
                Button("保存") {
                    saveClothing()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedImage == nil || isSaving)
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))
            
            Divider()
            
            // 内容区域
            ScrollView {
                VStack(spacing: 20) {
                    // 图片选择区域
                    imagePickerSection
                    
                    Divider()
                    
                    // 基本信息
                    basicInfoSection
                    
                    Divider()
                    
                    // 季节选择
                    seasonSection
                    
                    Divider()
                    
                    // 颜色选择
                    colorSection
                    
                    Divider()
                    
                    // 材质选择
                    materialSection
                }
                .padding()
            }
        }
        .frame(minWidth: 500, minHeight: 600)
        .alert("保存失败", isPresented: $showError) {
            Button("确定") { }
        } message: {
            Text(errorMessage)
        }
    }
    
    // MARK: - 图片选择区域
    
    private var imagePickerSection: some View {
        VStack(spacing: 12) {
            Text("选择图片")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if let image = selectedImage {
                // 显示已选择的图片
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 200)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
                
                Button("重新选择") {
                    openImagePicker()
                }
                .buttonStyle(.bordered)
            } else {
                // 图片选择占位区域
                Button(action: openImagePicker) {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        
                        Text("点击选择图片")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("支持 JPG、PNG 格式")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(style: StrokeStyle(lineWidth: 2, dash: [8]))
                            .foregroundColor(.secondary.opacity(0.3))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - 基本信息区域
    
    private var basicInfoSection: some View {
        VStack(spacing: 12) {
            Text("基本信息")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack {
                Text("类别")
                    .frame(width: 60, alignment: .leading)
                
                Picker("", selection: $category) {
                    ForEach(ClothingCategory.allCases, id: \.self) { cat in
                        Text(cat.rawValue).tag(cat)
                    }
                }
                .labelsHidden()
            }
            
            HStack {
                Text("子类别")
                    .frame(width: 60, alignment: .leading)
                
                TextField("如：T恤、衬衫", text: $subCategory)
                    .textFieldStyle(.roundedBorder)
            }
            
            HStack {
                Text("品牌")
                    .frame(width: 60, alignment: .leading)
                
                TextField("可选", text: $brand)
                    .textFieldStyle(.roundedBorder)
            }
            
            HStack {
                Text("价格")
                    .frame(width: 60, alignment: .leading)
                
                TextField("可选", text: $price)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }
    
    // MARK: - 季节选择区域
    
    private var seasonSection: some View {
        VStack(spacing: 12) {
            Text("适用季节")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 12) {
                ForEach(Season.allCases, id: \.identifier) { season in
                    Toggle(season.rawValue, isOn: Binding(
                        get: { selectedSeasons.contains(season.identifier) },
                        set: { isOn in
                            if isOn {
                                selectedSeasons.insert(season.identifier)
                            } else {
                                selectedSeasons.remove(season.identifier)
                            }
                        }
                    ))
                    .toggleStyle(.button)
                }
            }
        }
    }
    
    // MARK: - 颜色选择区域
    
    private var colorSection: some View {
        VStack(spacing: 12) {
            Text("颜色")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(ClothingColor.allCases, id: \.identifier) { color in
                    Toggle(color.rawValue, isOn: Binding(
                        get: { selectedColors.contains(color.identifier) },
                        set: { isOn in
                            if isOn {
                                selectedColors.insert(color.identifier)
                            } else {
                                selectedColors.remove(color.identifier)
                            }
                        }
                    ))
                    .toggleStyle(.button)
                }
            }
        }
    }
    
    // MARK: - 材质选择区域
    
    private var materialSection: some View {
        VStack(spacing: 12) {
            Text("材质")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(ClothingMaterial.allCases, id: \.identifier) { material in
                    Toggle(material.rawValue, isOn: Binding(
                        get: { selectedMaterials.contains(material.identifier) },
                        set: { isOn in
                            if isOn {
                                selectedMaterials.insert(material.identifier)
                            } else {
                                selectedMaterials.remove(material.identifier)
                            }
                        }
                    ))
                    .toggleStyle(.button)
                }
            }
        }
    }
    
    // MARK: - 图片选择
    
    private func openImagePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.jpeg, .png, .heic]
        panel.message = "选择一张衣服图片"
        panel.prompt = "选择"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                if let image = NSImage(contentsOf: url) {
                    self.selectedImage = image
                }
            }
        }
    }
    
    // MARK: - 保存
    
    private func saveClothing() {
        guard let image = selectedImage else {
            errorMessage = "请先选择一张图片"
            showError = true
            return
        }
        
        isSaving = true
        
        // 保存图片到 Application Support
        guard let imagePath = ImageManager.shared.saveImage(image) else {
            errorMessage = "图片保存失败"
            showError = true
            isSaving = false
            return
        }
        
        // 创建 ClothingItem 记录
        let item = ClothingItem.create(in: viewContext)
        item.imagePath = imagePath
        item.category = category.identifier
        item.subCategory = subCategory.isEmpty ? nil : subCategory
        item.brand = brand.isEmpty ? nil : brand
        item.season = Array(selectedSeasons)
        item.colors = Array(selectedColors)
        item.materials = Array(selectedMaterials)
        
        if let priceValue = Double(price), priceValue > 0 {
            item.price = priceValue
        }
        
        // 保存到 Core Data
        do {
            try viewContext.save()
            dismiss()
        } catch {
            errorMessage = "保存失败: \(error.localizedDescription)"
            showError = true
            // 删除已保存的图片
            ImageManager.shared.deleteImage(relativePath: imagePath)
        }
        
        isSaving = false
    }
}

#Preview {
    AddClothingView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
