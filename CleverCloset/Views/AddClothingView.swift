//
//  AddClothingView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import PhotosUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

struct AddClothingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let initialImage: PlatformImage?
    let prefilledResult: AIRecognitionResult?
    var onSaveSuccess: (() -> Void)?
    
    @State private var selectedImage: PlatformImage?
    @State private var originalImage: PlatformImage?
    @State private var isShowingImagePicker = false
    @State private var isRecognizing = false
    @State private var recognitionError: String?
    @State private var recognitionType: RecognitionType = AIConfigManager.shared.defaultRecognitionMode == .ai ? .ai : .local
    @State private var lowConfidenceWarning = false
    
    enum RecognitionType {
        case ai, local
    }
    
    @State private var category: ClothingCategory = .top
    @State private var subCategory: String = ""
    @State private var brand: String = ""
    @State private var selectedSeasons: Set<String> = []
    @State private var selectedColors: Set<String> = []
    @State private var selectedMaterials: Set<String> = []
    @State private var price: String = ""
    
    // AI Enriched Fields
    @State private var style: String = ""
    @State private var fit: String = ""
    @State private var pattern: String = ""
    @State private var aiDescription: String = ""
    @State private var selectedOccasions: Set<String> = []
    @State private var cutoutImage: PlatformImage? = nil
    @State private var photosPickerItem: PhotosPickerItem? = nil
    
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    @StateObject private var particleVM = ParticleViewModel()
    
    init(initialImage: PlatformImage? = nil, prefilledResult: AIRecognitionResult? = nil, onSaveSuccess: (() -> Void)? = nil) {
        self.initialImage = initialImage
        self.prefilledResult = prefilledResult
        self.onSaveSuccess = onSaveSuccess
    }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                header
                Divider()
                ScrollView {
                    VStack(spacing: 16) {
                        RecognitionStatusView(
                            isRecognizing: isRecognizing,
                            statusMessage: recognitionType == .local ? "正在进行本地 Vision 识别..." : "AI 正在识别中...",
                            error: recognitionError,
                            suggestion: lowConfidenceWarning ? "识别置信度较低，建议尝试 AI 深度识别" : nil,
                            onRetry: {
                                if let img = selectedImage { 
                                    if recognitionType == .local {
                                        performLocalRecognition(image: img)
                                    } else {
                                        performAIRecognition(image: img)
                                    }
                                }
                            },
                            onTryAI: { if let img = selectedImage { performAIRecognition(image: img) } })
                        
                        ImagePickerSection(
                            selectedImage: $selectedImage,
                            originalImage: $originalImage,
                            isRecognizing: isRecognizing,
                            onPickImage: openImagePicker,
                            onRetryRecognition: { if let img = selectedImage { performAIRecognition(image: img) } },
                            onLocalRecognition: { if let img = selectedImage { performLocalRecognition(image: img) } }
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
        .onChange(of: photosPickerItem) { oldValue, newValue in
            handlePhotosPickerChange(newValue)
        }
        .alert(L10n.AddClothing.saveFailed, isPresented: $showError) { Button(L10n.AddClothing.ok) {} } message: { Text(errorMessage) }
    }
    
    private var header: some View {
        HStack {
            Button(L10n.General.cancel) { dismiss() }.keyboardShortcut(.cancelAction)
            Spacer()
            Text(L10n.AddClothing.title).font(.headline)
            Spacer()
            Button(L10n.General.save) { saveClothing() }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedImage == nil || isSaving)
        }
        .padding().background(AppColors.surfaceBackground)
    }
    
    private var basicInfoSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text(L10n.Detail.basicInfo).font(.headline)
                Spacer()
                // 来源标签
                HStack(spacing: 4) {
                    Image(systemName: recognitionType == .local ? "eye.fill" : "sparkles")
                    Text(recognitionType == .local ? "本地 Vision" : "云端 AI")
                }
                .font(.system(size: 10, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(recognitionType == .local ? Color.green.opacity(0.1) : Color.blue.opacity(0.1))
                .foregroundColor(recognitionType == .local ? .green : .blue)
                .cornerRadius(8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Text(L10n.AddClothing.category).frame(width: 60, alignment: .leading)
                Picker("", selection: $category) {
                    ForEach(ClothingCategory.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }.labelsHidden()
            }
            HStack {
                Text(L10n.AddClothing.subcategory).frame(width: 60, alignment: .leading)
                TextField(L10n.AddClothing.subcategoryPlaceholder, text: $subCategory).textFieldStyle(.roundedBorder)
            }
            HStack {
                Text(L10n.AddClothing.brand).frame(width: 60, alignment: .leading)
                TextField(L10n.AddClothing.optional, text: $brand).textFieldStyle(.roundedBorder)
            }
            HStack {
                Text(L10n.AddClothing.price).frame(width: 60, alignment: .leading)
                TextField(L10n.AddClothing.optional, text: $price).textFieldStyle(.roundedBorder)
            }
            
            if !aiDescription.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.AddClothing.aiDescription).font(.subheadline).foregroundColor(.secondary)
                    Text(aiDescription)
                        .font(AppFonts.body(14))
                        .padding(12)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(12)
                }
                .padding(.top, 4)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.AddClothing.aiSuggestions).font(.subheadline).foregroundColor(.secondary)
                FlowLayout(spacing: 8) {
                    if !style.isEmpty { tagView(style, icon: "sparkles") }
                    if !fit.isEmpty { tagView(fit, icon: "person.fill") }
                    if !pattern.isEmpty { tagView(pattern, icon: "square.grid.2x2") }
                    ForEach(Array(selectedOccasions), id: \.self) { occ in
                        tagView(occ, icon: "mappin.and.ellipse")
                    }
                }
            }
        }
    }
    
    private func tagView(_ text: String, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10))
            Text(text).font(AppFonts.caption())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppColors.primary.opacity(0.1))
        .foregroundColor(AppColors.primary)
        .cornerRadius(15)
    }
    private var tagSections: some View {
        VStack(spacing: 16) {
            
            tagModule(title: L10n.AddClothing.applicableSeasons, items: Season.allCases) { (season: Season) in
                SeasonTagButton(season: season, isSelected: selectedSeasons.contains(season.identifier), action: {
                    if selectedSeasons.contains(season.identifier) { selectedSeasons.remove(season.identifier) }
                    else { selectedSeasons.insert(season.identifier) }
                })
            }
            Divider()
            tagModule(title: L10n.AddClothing.colors, items: ClothingColor.allCases) { (color: ClothingColor) in
                ColorTagButton(color: color, isSelected: selectedColors.contains(color.identifier), action: {
                    if selectedColors.contains(color.identifier) { selectedColors.remove(color.identifier) }
                    else { selectedColors.insert(color.identifier) }
                })
            }
            Divider()
            tagModule(title: L10n.AddClothing.materials, items: ClothingMaterial.allCases) { (material: ClothingMaterial) in
                MaterialTagButton(material: material, isSelected: selectedMaterials.contains(material.identifier), action: {
                    if selectedMaterials.contains(material.identifier) { selectedMaterials.remove(material.identifier) }
                    else { selectedMaterials.insert(material.identifier) }
                })
            }
        }
    }
    
    private func tagModule<T: CaseIterable & Identifiable, V: View>(title: String, items: T.AllCases, @ViewBuilder content: @escaping (T) -> V) -> some View {
        VStack(spacing: 8) {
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
            if let prefilled = prefilledResult {
                applyRecognitionResult(prefilled)
            } else {
                if AIConfigManager.shared.defaultRecognitionMode == .local {
                    performLocalRecognition(image: img)
                } else {
                    performAIRecognition(image: img)
                }
            }
        }
    }
    
    private func openImagePicker() {
        #if os(macOS)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg, .png, .heic]
        panel.begin { if $0 == .OK, let url = panel.url, let img = NSImage(contentsOf: url) {
            selectedImage = img; originalImage = img
            if AIConfigManager.shared.defaultRecognitionMode == .local {
                performLocalRecognition(image: img)
            } else {
                performAIRecognition(image: img)
            }
        }}
        #else
        // 在 iOS 上通常使用 PhotosPicker
        isShowingImagePicker = true
        #endif
    }
    
    private func performAIRecognition(image: PlatformImage) {
        guard AIConfigManager.shared.isCurrentProviderConfigured else {
            recognitionError = L10n.AddClothing.errorNoAIConfig; return
        }
        recognitionType = .ai
        lowConfidenceWarning = false
        isRecognizing = true; recognitionError = nil
        Task {
            let dominantColor = await VisualColorService.shared.extractDominantColorHex(from: image)
            if let result = await AIRecognitionService.shared.recognizeClothing(image: image) {
                await MainActor.run { applyRecognitionResult(result, dominantColor: dominantColor); isRecognizing = false }
            } else {
                await MainActor.run { recognitionError = L10n.AddClothing.errorAIRecognitionFailed; isRecognizing = false }
            }
        }
    }
    
    private func performLocalRecognition(image: PlatformImage) {
        recognitionType = .local
        lowConfidenceWarning = false
        isRecognizing = true; recognitionError = nil
        Task {
            let dominantColor = await VisualColorService.shared.extractDominantColorHex(from: image)
            if let result = await LocalVisionService.shared.recognize(image: image) {
                await MainActor.run { 
                    applyLocalResult(result, dominantColor: dominantColor)
                    lowConfidenceWarning = !result.isConfident
                    isRecognizing = false 
                }
            } else {
                await MainActor.run { recognitionError = "本地识别未发现匹配项"; isRecognizing = false }
            }
        }
    }
    
    private func applyLocalResult(_ result: LocalVisionResult, dominantColor: String?) {
        if let cat = ClothingCategory.from(identifier: result.category) { category = cat }
        if let subCat = ClothingSubCategory.from(identifier: result.subCategory) {
            subCategory = subCat.displayName
        }
        selectedColors = Set(result.colors)
        if let hex = dominantColor { selectedColors.insert(hex) }
    }
    
    private func handlePhotosPickerChange(_ item: PhotosPickerItem?) {
        guard let item = item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = PlatformImage(data: data) {
                await MainActor.run {
                    selectedImage = image
                    originalImage = image
                    if AIConfigManager.shared.defaultRecognitionMode == .local {
                        performLocalRecognition(image: image)
                    } else {
                        performAIRecognition(image: image)
                    }
                    photosPickerItem = nil
                }
            }
        }
    }
    
    private func applyRecognitionResult(_ result: AIRecognitionResult, dominantColor: String? = nil) {
        if let cat = ClothingCategory.from(identifier: result.category) { category = cat }
        
        // Try to match subCategory identifier to our enum for localization
        if let subCat = ClothingSubCategory.from(identifier: result.subCategory) {
            subCategory = subCat.displayName
        } else {
            subCategory = result.subCategory
        }
        
        brand = result.brand ?? ""
        selectedSeasons = Set(result.season)
        selectedColors = Set(result.colors ?? [])
        if let hex = dominantColor { selectedColors.insert(hex) }
        selectedMaterials = Set(result.materials ?? [])
        
        // Populate enriched fields
        style = result.style ?? ""
        fit = result.fit ?? ""
        pattern = result.pattern ?? ""
        aiDescription = result.description ?? ""
        selectedOccasions = Set(result.occasion ?? [])
        
        // Handle AI-generated cutout
        if let base64 = result.cutoutImageBase64, let data = Data(base64Encoded: base64), let img = PlatformImage(data: data) {
            cutoutImage = img
            selectedImage = img // Automatically use cutout as primary image if AI provided it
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
            let item = ClothingItem()
            item.imagePath = path; item.category = category.identifier
            item.subCategory = subCategory.isEmpty ? nil : subCategory
            item.brand = brand.isEmpty ? nil : brand
            item.season = Array(selectedSeasons); item.colors = Array(selectedColors); item.materials = Array(selectedMaterials)
            if let p = Double(price) { item.price = p }
            
            // Save enriched metadata
            item.style = style.isEmpty ? nil : style
            item.fit = fit.isEmpty ? nil : fit
            item.pattern = pattern.isEmpty ? nil : pattern
            item.occasion = Array(selectedOccasions)
            item.aiDescription = aiDescription.isEmpty ? nil : aiDescription
            
            if let cutout = cutoutImage, let cutoutPath = ImageManager.shared.saveImage(cutout) {
                item.cutoutImagePath = cutoutPath
            }
            
            modelContext.insert(item)
            try? modelContext.save()
            Task { await SpotlightService.shared.indexItem(item) }
            onSaveSuccess?()
            dismiss()
        }
    }
}
