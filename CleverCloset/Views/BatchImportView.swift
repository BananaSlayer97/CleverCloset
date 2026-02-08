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
    @State private var selectedItemID: IdentifiableUUID? // ✨ 使用包装类型
    
    var body: some View {
        VStack(spacing: 0) {
            // 顶部工具栏
            HStack {
                Text("批量导入")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
                
                if !service.items.isEmpty {
                    Text("已添加 \(service.items.count) 张")
                        .foregroundColor(.secondary)
                }
                
                Button("添加图片") {
                    openFilePanel()
                }
                .disabled(service.isProcessing)
            }
            .padding()
            .background(.ultraThinMaterial)
            
            // 主要内容区域
            ZStack {
                if service.items.isEmpty {
                    // 空状态 / 拖拽提示
                    VStack(spacing: 20) {
                        Image(systemName: "square.and.arrow.down.on.square")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary.opacity(0.5))
                        
                        Text("拖拽图片到这里")
                            .font(.title3)
                            .foregroundColor(.secondary)
                        
                        Text("支持 JPG, PNG 格式")
                            .font(.caption)
                            .foregroundColor(.secondary.opacity(0.7))
                        
                        Button("或点击选择文件") {
                            openFilePanel()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .padding(.top, 10)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(isTargeted ? Color.primary.opacity(0.1) : Color.clear)
                } else {
                    // 网格视图
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)], spacing: 16) {
                            ForEach(service.items) { item in
                                BatchItemCard(item: item)
                                    .onTapGesture {
                                        if item.status == .success {
                                            selectedItemID = IdentifiableUUID(uuid: item.id)
                                        }
                                    }
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            if let index = service.items.firstIndex(of: item) {
                                                service.removeItem(at: index)
                                            }
                                        } label: {
                                            Label("移除", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .padding()
                    }
                    .sheet(item: $selectedItemID) { item in
                        EditBatchItemView(itemID: item.uuid)
                    }
                }
            }
            .onDrop(of: [.image, .fileURL], isTargeted: $isTargeted) { providers in
                loadImages(from: providers)
                return true
            }
            
            // 底部操作栏
            if !service.items.isEmpty {
                HStack {
                    Button(role: .destructive) {
                        service.clearAll()
                    } label: {
                        Text("清空")
                    }
                    .disabled(service.isProcessing)
                    
                    Spacer()
                    
                    if service.isProcessing {
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                            Text("正在处理...请稍候")
                                .foregroundColor(.secondary)
                        }
                    } else {
                        let successCount = service.items.filter { $0.status == .success }.count
                        Button {
                            saveAll()
                        } label: {
                            Text("保存全部 (\(successCount))")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(successCount == 0)
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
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
                service.addImages(from: panel.urls)
            }
        }
    }
    
    private func loadImages(from providers: [NSItemProvider]) {
        Task {
            var urls: [URL] = []
            for provider in providers {
                if let url = await provider.loadURL() {
                    urls.append(url)
                }
            }
            
            await MainActor.run {
                if !urls.isEmpty {
                    service.addImages(from: urls)
                }
            }
        }
    }
    
    private func saveAll() {
        service.saveAll(in: viewContext)
        ThemeManager.shared.showToast("批量导入成功！", type: .success)
        if service.items.isEmpty {
            dismiss()
        }
    }
}

// MARK: - 单个图片卡片

struct BatchItemCard: View {
    let item: BatchImportItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 图片区域
            ZStack {
                Image(nsImage: item.processedImage ?? item.originalImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 160)
                    .clipped()
                    .background(Color.secondary.opacity(0.1))
                
                // 状态遮罩
                switch item.status {
                case .pending:
                    Color.black.opacity(0.3)
                    Image(systemName: "hourglass")
                        .foregroundColor(.white)
                        .font(.title)
                case .processing:
                    Color.black.opacity(0.3)
                    ProgressView()
                        .tint(.white)
                        .controlSize(.large)
                case .failed(let msg):
                    Color.red.opacity(0.6)
                    VStack {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.title)
                        Text(msg)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundColor(.white)
                    .padding(4)
                case .success:
                    if item.processedImage != nil {
                        // AI 去背成功标志 (已禁用自动去背，此处逻辑其实不会触发，但为了代码整洁可以保留或移除)
                        // 若将来手动去背，可复用此UI
                        VStack {
                            HStack {
                                Spacer()
                                Image(systemName: "scissors.badge.ellipsis")
                                    .foregroundStyle(.white)
                                    .padding(4)
                                    .background(Circle().fill(Color.purple))
                            }
                            Spacer()
                        }
                        .padding(4)
                    }
                }
            }
            
            // 信息区域
            VStack(alignment: .leading, spacing: 4) {
                if let result = item.result {
                    Text(result.subCategory)
                        .font(.headline)
                        .lineLimit(1)
                    
                    HStack {
                        Text(result.category)
                        Spacer()
                        if let brand = result.brand {
                            Text(brand)
                                .foregroundColor(.secondary)
                        }
                    }
                    .font(.caption)
                } else {
                    Text("等待识别...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                }
            }
            .padding(8)
            .background(Color(nsColor: .controlBackgroundColor))
        }
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
        .shadow(radius: 2)
    }
}

// MARK: - Helper Extension

extension NSItemProvider {
    func loadURL() async -> URL? {
        return await withCheckedContinuation { continuation in
            // 尝试加载为 URL
            if hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    if let data = item as? Data,
                       let url = URL(dataRepresentation: data, relativeTo: nil) {
                        continuation.resume(returning: url)
                    } else if let url = item as? URL {
                        continuation.resume(returning: url)
                    } else {
                        continuation.resume(returning: nil)
                    }
                }
            } else {
                continuation.resume(returning: nil)
            }
        }
    }
}

// ✨ 为 UUID 提供 Identifiable 包装，避免直接扩展 UUID 触发 Swift 6 警告
struct IdentifiableUUID: Identifiable {
    let uuid: UUID
    var id: UUID { uuid }
}

