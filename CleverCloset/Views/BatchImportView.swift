//
//  BatchImportView.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
import UniformTypeIdentifiers

struct BatchImportView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var service = BatchAddingService.shared
    
    @State private var isTargeted = false
    @State private var selectedItemID: IdentifiableUUID?
    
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
        .frame(minWidth: 600, minHeight: 400)
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Text("批量导入").font(.title2).fontWeight(.bold)
            Spacer()
            if service.isProcessing { ProgressView().controlSize(.small).padding(.trailing, 8) }
            Button(action: openFilePanel) { Label("选择图片...", systemImage: "plus") }
                .disabled(service.isProcessing)
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.and.arrow.down.on.square").font(.system(size: 48)).foregroundColor(.secondary)
            Text("拖拽图片到这里或点击右上角添加").font(.title3).foregroundColor(.secondary)
            Text("支持批量导入衣物图片，AI 将自动识别分类").font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isTargeted ? Color.primary.opacity(0.1) : Color.clear)
    }
    
    private var itemsGridView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)], spacing: 16) {
                ForEach(service.items) { item in
                    BatchItemCard(item: item)
                        .onTapGesture { selectedItemID = IdentifiableUUID(uuid: item.id) }
                }
            }
            .padding()
        }
        .sheet(item: $selectedItemID) { item in
            EditBatchItemView(itemID: item.uuid)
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
    
    private func openFilePanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        panel.allowedContentTypes = [.image]
        
        panel.begin { response in
            if response == .OK {
                loadImages(from: panel.urls)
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
