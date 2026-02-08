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
    
    // 初始图片 (从外部传入)
    let initialImage: NSImage?
    
    // 图片状态
    @State private var selectedImage: NSImage?
    @State private var originalImage: NSImage? // 保存原图用于撤销
    @State private var isShowingImagePicker = false
    @State private var isRemovingBackground = false
    
    // AI 识别状态
    @State private var isRecognizing = false
    @State private var recognitionError: String?
    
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
                    // AI 识别状态提示
                    if isRecognizing {
                        HStack(spacing: 12) {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("AI 正在识别中...")
                                .font(AppFonts.body())
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppColors.primary.opacity(0.1))
                        .cornerRadius(12)
                    } else if let error = recognitionError {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundColor(.orange)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("AI 识别失败")
                                    .font(AppFonts.headline())
                                Text(error)
                                    .font(AppFonts.caption())
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button("重试") {
                                if let image = selectedImage {
                                    performAIRecognition(image: image)
                                }
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(12)
                    }
                    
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
        .onAppear {
            if let image = initialImage {
                selectedImage = image
                originalImage = image
                performAIRecognition(image: image)
            }
        }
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
                ZStack {
                    // 如果已去背，添加一个淡灰色背景以突显主体
                    if isRemovingBackground == false && originalImage != nil && selectedImage != originalImage {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(nsColor: .controlBackgroundColor))
                            .frame(maxHeight: 200)
                    }
                    
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 200)
                        .cornerRadius(12)
                        .shadow(radius: (originalImage != nil && selectedImage != originalImage) ? 4 : 0, y: 2) // 添加投影
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                        )
                    
                    if isRemovingBackground {
                        ZStack {
                            Color.black.opacity(0.3).cornerRadius(12)
                            ProgressView()
                                .controlSize(.large)
                        }
                        .frame(maxHeight: 200)
                    }
                }
                
                HStack {
                    Button("重新选择") {
                        openImagePicker()
                    }
                    .buttonStyle(.bordered)
                    .disabled(isRemovingBackground)
                    
                    if !isRecognizing {
                        Button("重新识别") {
                            performAIRecognition(image: image)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isRemovingBackground)
                    }
                    
                    // AI 抠图按钮
                    if #available(macOS 14.0, *) {
                        if originalImage != nil && selectedImage != originalImage {
                            // 已去背，显示撤销
                            Button {
                                if let original = originalImage {
                                    selectedImage = original
                                }
                            } label: {
                                Label("恢复原图", systemImage: "arrow.uturn.backward")
                            }
                            .buttonStyle(.bordered)
                            .disabled(isRemovingBackground)
                        } else {
                            // 未去背
                            Button {
                                performBackgroundRemoval()
                            } label: {
                                Label("一键去背", systemImage: "scissors")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)
                            .disabled(isRemovingBackground)
                        }
                    }
                }
            } else {
                // 图片选择占位区域
                Button(action: openImagePicker) {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.badge.plus")
                        // ... (rest of the code)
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
                
                TextField("如:T恤、衬衫", text: $subCategory)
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
                    self.originalImage = image
                    performAIRecognition(image: image)
                }
            }
        }
    }
    
    // MARK: - AI 识别
    
    private func performAIRecognition(image: NSImage) {
        // 检查当前提供商是否已配置
        guard AIConfigManager.shared.isCurrentProviderConfigured else {
            let provider = AIConfigManager.shared.currentProvider
            recognitionError = "未配置 \(provider.displayName) API Key,请在设置中配置"
            return
        }
        
        isRecognizing = true
        recognitionError = nil
        
        Task {
            let result = await AIRecognitionService.shared.recognizeClothing(image: image)
            isRecognizing = false
            
            guard let result = result else {
                recognitionError = "识别失败,请检查网络连接或 API Key 是否正确"
                return
            }
            
            // 填充识别结果
            applyRecognitionResult(result)
        }
    }
    
    private func applyRecognitionResult(_ result: AIRecognitionResult) {
        // 类别
        if let recognizedCategory = ClothingCategory.allCases.first(where: { $0.identifier == result.category }) {
            category = recognizedCategory
        }
        
        // 子类别
        if !result.subCategory.isEmpty {
            subCategory = result.subCategory
        }
        
        // 品牌
        if let brand = result.brand, !brand.isEmpty {
            self.brand = brand
        }
        
        // 季节
        selectedSeasons = Set(result.season)
        
        // 颜色
        selectedColors = Set(result.colors)
        
        // 材质
        selectedMaterials = Set(result.materials)
    }
    
    // MARK: - AI 抠图
    
    private func performBackgroundRemoval() {
        guard let image = selectedImage else { return }
        
        isRemovingBackground = true
        
        Task {
            do {
                let processedImage = try await ImageProcessingService.shared.removeBackground(from: image)
                await MainActor.run {
                    self.selectedImage = processedImage
                    self.isRemovingBackground = false
                    ThemeManager.shared.showToast("已移除背景并自动裁剪 ✨", type: .success)
                }
            } catch {
                await MainActor.run {
                    self.isRemovingBackground = false
                    // 可选: 显示错误，这里简单打印
                    print("去背失败: \(error.localizedDescription)")
                    self.errorMessage = "去背失败: \(error.localizedDescription)"
                    self.showError = true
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
            ThemeManager.shared.showToast("新衣物已成功入库 👕", type: .success)
            dismiss()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: "保存衣物")
            // 删除已保存的图片
            ImageManager.shared.deleteImage(relativePath: imagePath)
        }
        
        isSaving = false
    }
}

#Preview {
    AddClothingView(initialImage: nil)
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
