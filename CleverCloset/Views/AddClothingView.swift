//
//  AddClothingView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import UniformTypeIdentifiers
import PhotosUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

struct AddClothingView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    let initialImage: PlatformImage?
    
    @State private var selectedImage: PlatformImage?
    @State private var originalImage: PlatformImage?
    @State private var isShowingImagePicker = false
    @State private var isRemovingBackground = false
    @State private var isRecognizing = false
    @State private var recognitionError: String?
    
    @State private var category: ClothingCategory = .top
    @State private var subCategory: String = ""
    @State private var brand: String = ""
    @State private var selectedSeasons: Set<String> = []
    @State private var selectedColors: Set<String> = []
    @State private var selectedMaterials: Set<String> = []
    @State private var price: String = ""
    @State private var photosPickerItem: PhotosPickerItem? = nil
    
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    @StateObject private var particleVM = ParticleViewModel()
    
    init(initialImage: PlatformImage? = nil) {
        self.initialImage = initialImage
    }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                header
                Divider()
                ScrollView {
                    VStack(spacing: 20) {
                        AIRecognitionStatusView(isRecognizing: isRecognizing, error: recognitionError, onRetry: {
                            if let img = selectedImage { performAIRecognition(image: img) }
                        })
                        
                        ImagePickerSection(
                            selectedImage: $selectedImage,
                            originalImage: $originalImage,
                            isRemovingBackground: $isRemovingBackground,
                            isRecognizing: isRecognizing,
                            onPickImage: openImagePicker,
                            onRetryRecognition: { if let img = selectedImage { performAIRecognition(image: img) } },
                            onRemoveBackground: performBackgroundRemoval
                        )
                        .overlay {
                            #if !os(macOS)
                            PhotosPicker(selection: $photosPickerItem, matching: .images) {
                                Color.clear
                            }
                            #endif
                        }
                        
                        Divider()
                        basicInfoSection
                        Divider()
                        tagSections
                    }
                    .padding()
                }
            }
            
            ParticleEffectOverlay(viewModel: particleVM)
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 600)
        #endif
        .onAppear { handleInitialImage() }
        .onChange(of: photosPickerItem) { newItem in
            handlePhotosPickerChange(newItem)
        }
        .alert("保存失败", isPresented: $showError) { Button("确定") {} } message: { Text(errorMessage) }
    }
    
    private var header: some View {
        HStack {
            Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
            Spacer()
            Text("添加衣服").font(.headline)
            Spacer()
            Button("保存") { saveClothing() }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedImage == nil || isSaving)
        }
        .padding().background(AppColors.surfaceBackground)
    }
    
    private var basicInfoSection: some View {
        VStack(spacing: 12) {
            Text("基本信息").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Text("类别").frame(width: 60, alignment: .leading)
                Picker("", selection: $category) {
                    ForEach(ClothingCategory.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.labelsHidden()
            }
            HStack {
                Text("子类别").frame(width: 60, alignment: .leading)
                TextField("如:T恤、衬衫", text: $subCategory).textFieldStyle(.roundedBorder)
            }
            HStack {
                Text("品牌").frame(width: 60, alignment: .leading)
                TextField("可选", text: $brand).textFieldStyle(.roundedBorder)
            }
            HStack {
                Text("价格").frame(width: 60, alignment: .leading)
                TextField("可选", text: $price).textFieldStyle(.roundedBorder)
            }
        }
    }
    
    private var tagSections: some View {
        VStack(spacing: 20) {
            
            tagModule(title: "适用季节", items: Season.allCases) { (season: Season) in
                SeasonTagButton(season: season, isSelected: selectedSeasons.contains(season.identifier), action: {
                    if selectedSeasons.contains(season.identifier) { selectedSeasons.remove(season.identifier) }
                    else { selectedSeasons.insert(season.identifier) }
                })
            }
            Divider()
            tagModule(title: "颜色", items: ClothingColor.allCases) { (color: ClothingColor) in
                ColorTagButton(color: color, isSelected: selectedColors.contains(color.identifier), action: {
                    if selectedColors.contains(color.identifier) { selectedColors.remove(color.identifier) }
                    else { selectedColors.insert(color.identifier) }
                })
            }
            Divider()
            tagModule(title: "材质", items: ClothingMaterial.allCases) { (material: ClothingMaterial) in
                MaterialTagButton(material: material, isSelected: selectedMaterials.contains(material.identifier), action: {
                    if selectedMaterials.contains(material.identifier) { selectedMaterials.remove(material.identifier) }
                    else { selectedMaterials.insert(material.identifier) }
                })
            }
        }
    }
    
    private func tagModule<T: CaseIterable & Identifiable, V: View>(title: String, items: T.AllCases, @ViewBuilder content: @escaping (T) -> V) -> some View {
        VStack(spacing: 12) {
            Text(title).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(Array(items), id: \.id) { content($0) }
            }
        }
    }
    
    // MARK: - Logic
    
    private func handleInitialImage() {
        if let img = initialImage {
            selectedImage = img; originalImage = img
            performAIRecognition(image: img)
        }
    }
    
    private func openImagePicker() {
        #if os(macOS)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg, .png, .heic]
        panel.begin { if $0 == .OK, let url = panel.url, let img = NSImage(contentsOf: url) {
            selectedImage = img; originalImage = img; performAIRecognition(image: img)
        }}
        #else
        // 在 iOS 上通常使用 PhotosPicker
        isShowingImagePicker = true
        #endif
    }
    
    private func performAIRecognition(image: PlatformImage) {
        guard AIConfigManager.shared.isCurrentProviderConfigured else {
            recognitionError = "未配置 AI API Key"; return
        }
        isRecognizing = true; recognitionError = nil
        Task {
            if let result = await AIRecognitionService.shared.recognizeClothing(image: image) {
                await MainActor.run { applyRecognitionResult(result); isRecognizing = false }
            } else {
                await MainActor.run { recognitionError = "识别失败"; isRecognizing = false }
            }
        }
    }
    
    private func handlePhotosPickerChange(_ item: PhotosPickerItem?) {
        guard let item = item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = PlatformImage(data: data) {
                await MainActor.run {
                    selectedImage = image
                    originalImage = image
                    performAIRecognition(image: image)
                    photosPickerItem = nil
                }
            }
        }
    }
    
    private func applyRecognitionResult(_ result: AIRecognitionResult) {
        if let cat = ClothingCategory.allCases.first(where: { $0.identifier == result.category }) { category = cat }
        subCategory = result.subCategory; brand = result.brand ?? ""
        selectedSeasons = Set(result.season); selectedColors = Set(result.colors); selectedMaterials = Set(result.materials)
    }
    
    private func performBackgroundRemoval() {
        guard let img = selectedImage else { return }
        isRemovingBackground = true
        Task {
            do {
                let processed = try await ImageProcessingService.shared.removeBackground(from: img)
                await MainActor.run { selectedImage = processed; isRemovingBackground = false }
            } catch {
                await MainActor.run { recognitionError = error.localizedDescription; isRemovingBackground = false }
            }
        }
    }
    
    private func saveClothing() {
        guard let img = selectedImage, let path = ImageManager.shared.saveImage(img) else { return }
        isSaving = true
        
        // Celebration!
        HapticManager.shared.success()
        let center = CGPoint(x: 250, y: 50) // Proximately where the save button is
        particleVM.emit(at: center, count: 40)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            let item = ClothingItem.create(in: viewContext)
            item.imagePath = path; item.category = category.identifier
            item.subCategory = subCategory.isEmpty ? nil : subCategory
            item.brand = brand.isEmpty ? nil : brand
            item.season = Array(selectedSeasons); item.colors = Array(selectedColors); item.materials = Array(selectedMaterials)
            if let p = Double(price) { item.price = p }
            try? viewContext.save()
            dismiss()
        }
    }
}
