//
//  BatchImportView.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
import UniformTypeIdentifiers
import PhotosUI

struct BatchImportView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var service = BatchAddingService.shared
    
    @State private var isTargeted = false
    @State private var selectedItemID: IdentifiableUUID?
    @State private var photosPickerItems: [PhotosPickerItem] = []
    @State private var editingItem: BatchImportItem?
    
    var body: some View {
        VStack(spacing: 0) {
            // 顶部工具栏
            headerView.padding().background(.ultraThinMaterial)
            
            // 主要内容区域
            ZStack {
                if service.items.isEmpty { emptyStateView } else { itemsGridView }
            }
            .onDrop(of: [.image, .fileURL], isTargeted: $isTargeted) { providers in
                loadImages(from: providers)
                return true
            }
            
            // 底部操作栏
            if !service.items.isEmpty { bottomBar.padding().background(.ultraThinMaterial) }
        }
        #if os(macOS)
        .frame(minWidth: 600, minHeight: 400)
        #endif
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Text("批量导入").font(.title2).fontWeight(.bold)
            Spacer()
            if service.isProcessing { ProgressView().controlSize(.small).padding(.trailing, 8) }
            
            #if os(macOS)
            Picker("", selection: $service.recognitionMode) {
                Text("AI 识别").tag(BatchAddingService.RecognitionMode.ai)
                Text("本地 Vision").tag(BatchAddingService.RecognitionMode.local)
            }
            .pickerStyle(.segmented).frame(width: 200)
            
            Button(action: openFilePanel) { Label("选择图片...", systemImage: "plus") }
                .disabled(service.isProcessing)
            #else
            HStack {
                Picker("", selection: $service.recognitionMode) {
                    Text("AI").tag(BatchAddingService.RecognitionMode.ai)
                    Text("本地").tag(BatchAddingService.RecognitionMode.local)
                }
                .pickerStyle(.segmented).frame(width: 100)
                
                PhotosPicker(selection: $photosPickerItems, matching: .images) {
                    Label("选择图片...", systemImage: "plus")
                }
                .onChange(of: photosPickerItems) { _, newItems in
                    handlePhotosPickerChange(newItems)
                }
            }
            .disabled(service.isProcessing)
            #endif
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.and.arrow.down.on.square").font(.system(size: 48)).foregroundColor(.secondary)
            #if os(iOS)
            Text("点击右上角添加图片").font(.title3).foregroundColor(.secondary)
            #else
            Text("拖拽图片到这里或点击右上角添加").font(.title3).foregroundColor(.secondary)
            #endif
            Text("支持批量导入衣物图片，AI 将自动识别分类").font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isTargeted ? Color.primary.opacity(0.1) : Color.clear)
    }
    
    private var itemsGridView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)], spacing: 16) {
                ForEach(service.items) { item in
                    BatchItemCard(item: item, onEdit: {
                        editingItem = item
                    })
                }
            }
            .padding()
        }
        .sheet(item: $editingItem) { item in
            AddClothingView(initialImage: item.originalImage, prefilledResult: item.result) {
                // onSaveSuccess 回调
                if let index = service.items.firstIndex(where: { $0.id == item.id }) {
                    service.removeItem(at: index)
                }
            }
        }
    }
    
    private var bottomBar: some View {
        HStack {
            Button(role: .destructive) { service.clearAll() } label: { Text("清空") }
            Spacer()
            let successCount = service.items.filter { if case .success = $0.status { return true } else { return false } }.count
            Text("已识别 \(successCount)/\(service.items.count)").font(.caption).foregroundColor(.secondary)
            Button(action: saveAll) { Text("全部保存入库") }
                .buttonStyle(.borderedProminent)
                .disabled(successCount == 0)
        }
    }
    
    // MARK: - Actions
    
    #if os(macOS)
    private func openFilePanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        panel.allowedContentTypes = [UTType.image]
        
        panel.begin { response in
            if response == .OK {
                loadImages(from: panel.urls)
            }
        }
    }
    #endif
    
    private func handlePhotosPickerChange(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        
        Task {
            var newURLs: [URL] = []
            
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
                    try? data.write(to: tempURL)
                    newURLs.append(tempURL)
                }
            }
            
            await MainActor.run {
                service.addImages(from: newURLs)
                photosPickerItems = [] // 重置以允许再次选择
            }
        }
    }
    
    private func loadImages(from urls: [URL]) {
        service.addImages(from: urls)
    }
    
    private func loadImages(from providers: [NSItemProvider]) {
        Task {
            var urls: [URL] = []
            for provider in providers {
                if let url = await provider.loadURL() {
                    urls.append(url)
                }
            }
            let validUrls = urls
            await MainActor.run {
                service.addImages(from: validUrls)
            }
        }
    }
    
    private func saveAll() {
        service.saveAll(in: viewContext)
        ThemeManager.shared.showToast("批量导入成功！", type: .success)
        if service.items.isEmpty { dismiss() }
    }
}
