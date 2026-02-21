//
//  AddOutfitRecordView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - Canvas Transform State
struct ItemTransform: Equatable {
    var offset: CGSize = .zero
    var scale: CGFloat = 1.0
    var rotation: Angle = .zero
    var zIndex: Double = 0
}

// MARK: - Redesigned Add Outfit View
struct AddOutfitRecordView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    // SwiftData Query
    @Query(sort: \ClothingItem.category, order: .forward)
    private var allItems: [ClothingItem]
    
    // State
    @State private var selectedItems: Set<ClothingItem> = []
    @State private var itemTransforms: [String: ItemTransform] = [:]
    @State private var date = Date()
    @State private var note = ""
    @State private var selectedCategory: ClothingCategory = .top // 当前聚焦的分类
    
    // Poster State
    @State private var generatedPoster: Image?
    @State private var showPosterSheet = false
    @StateObject private var particleVM = ParticleViewModel()
    @State private var isCelebrating = false
    
    // Existing Record (Edit Mode)
    var existingRecord: OutfitRecord?
    var preSelectedItems: [ClothingItem]
    var animation: Namespace.ID?
    var onDismiss: (() -> Void)?
    
    init(existingRecord: OutfitRecord? = nil, preSelectedItems: [ClothingItem] = [], animation: Namespace.ID? = nil, onDismiss: (() -> Void)? = nil) {
        self.existingRecord = existingRecord
        self.preSelectedItems = preSelectedItems
        self.animation = animation
        self.onDismiss = onDismiss
        if let record = existingRecord {
            _date = State(initialValue: record.date ?? Date())
            _note = State(initialValue: record.note ?? "")
            if let items = record.items {
                _selectedItems = State(initialValue: Set(items))
            }
        } else if !preSelectedItems.isEmpty {
            _selectedItems = State(initialValue: Set(preSelectedItems))
        }
    }
    
    var body: some View {
        ZStack {
            // Background
            AppColors.surfaceBackground.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 1. Top Bar
                headerView
                    .padding()
                    .background(.ultraThinMaterial)
                
                ScrollView {
                    VStack(spacing: 24) {
                        // 2. Look Preview (Mannequin Area)
                        lookPreviewSection
                        
                        // 3. Selection Area (Category Rows)
                        selectionSection
                    }
                    .padding(.bottom, 100)
                }
            }
            
            // 4. Floating Save Button
            VStack {
                Spacer()
                saveButton
                    .padding()
            }
            
            // Celebration Overlay
            ParticleEffectOverlay(viewModel: particleVM)
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Button("取消") {
                if let onDismiss = onDismiss { onDismiss() } else { dismiss() }
            }
                .foregroundColor(.secondary)
            
            Spacer()
            
            VStack(spacing: 0) {
                Text(existingRecord == nil ? "记录今日穿搭" : "编辑穿搭记录")
                    .font(AppFonts.headline().weight(.bold))
                DatePicker("", selection: $date, displayedComponents: .date)
                    .labelsHidden()
            }
            
            Spacer()
            
            // Placeholder to balance layout
            Text("取消").opacity(0)
        }
    }
    
    private var lookPreviewSection: some View {
        VStack(spacing: 16) {
            // Preview Canvas
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.white.opacity(0.5))
                    .frame(height: 360)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )
                
                if selectedItems.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "hand.draw")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("点击下方衣物添加到画布")
                            .font(AppFonts.headline())
                            .foregroundColor(.secondary)
                        Text("支持自由拖拽、缩放、组合搭配")
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary.opacity(0.7))
                    }
                } else {
                    // 自由交互画布 (Freeform Canvas)
                    GeometryReader { geometry in
                        ZStack {
                            ForEach(sortedSelectedItems) { item in
                                let id = item.id.uuidString
                                
                                CanvasItemView(item: item, transform: Binding(
                                    get: { itemTransforms[id] ?? ItemTransform() },
                                    set: { itemTransforms[id] = $0 }
                                ), animation: animation, isHero: preSelectedItems.contains(item)) {
                                    // 点击置于顶层
                                    if let maxZ = itemTransforms.values.map({ $0.zIndex }).max() {
                                        itemTransforms[id]?.zIndex = maxZ + 1
                                    }
                                }
                                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                            }
                        }
                        .clipped()
                    }
                }
            }
            .frame(height: 360)
            .padding(.horizontal)
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
            
            // Note Field
            TextField("输入备注 (如: 约会, 商务, 心情不错...)", text: $note)
                .textFieldStyle(PlainTextFieldStyle())
                .padding()
                .background(Color.white.opacity(0.5))
                .cornerRadius(12)
                .padding(.horizontal)
                
            // Premium Export Feature
            if !selectedItems.isEmpty {
                Button(action: {
                    generatedPoster = renderPoster()
                    showPosterSheet = true
                }) {
                    Label("生成 OOTD 海报", systemImage: "paintbrush.pointed")
                        .font(AppFonts.headline(16))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppColors.primary)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
            }
        }
    }
    
    @MainActor
    private func renderPoster() -> Image? {
        let posterView = ZStack {
            Color(AppColors.surfaceBackground)
            
            // Branding Watermark
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text("CleverCloset")
                        .font(AppFonts.headline(20))
                        .foregroundColor(AppColors.primary.opacity(0.3))
                        .padding(32)
                }
            }
            
            // Items
            ZStack {
                ForEach(sortedSelectedItems) { item in
                    let id = item.id.uuidString
                    let transform = itemTransforms[id] ?? ItemTransform()
                    
                    if let path = item.cutoutImagePath ?? item.imagePath, let img = ImageManager.shared.loadImage(relativePath: path) {
                        Image(platformImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 180, height: 180)
                            .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
                            .scaleEffect(transform.scale)
                            .rotationEffect(transform.rotation)
                            .offset(x: transform.offset.width, y: transform.offset.height)
                    }
                }
            }
            .frame(width: 400, height: 400) // Match approx canvas interaction zone
            
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text(date, style: .date)
                    .font(AppFonts.title(28))
                    .foregroundColor(AppColors.textPrimary)
                if !note.isEmpty {
                    Text(note)
                        .font(AppFonts.body(16))
                        .foregroundColor(AppColors.textSecondary)
                }
                Spacer()
            }
            .padding(32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 600, height: 800)
        
        let renderer = ImageRenderer(content: posterView)
        renderer.scale = 2.0 // High Resolution export
        
        #if os(macOS)
        if let nsImage = renderer.nsImage {
            return Image(nsImage: nsImage)
        }
        #else
        if let uiImage = renderer.uiImage {
            return Image(uiImage: uiImage)
        }
        #endif
        return nil
    }
    
    private var selectionSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(ClothingCategory.allCases, id: \.identifier) { category in
                let items = allItems.filter { $0.category == category.identifier }
                if !items.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(category.rawValue)
                            .font(AppFonts.title(20))
                            .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                Spacer().frame(width: 0) // Leading padding fix
                                ForEach(items) { item in
                                    SelectionCard(item: item, isSelected: selectedItems.contains(item))
                                        .onTapGesture {
                                            toggleSelection(item)
                                        }
                                }
                                Spacer().frame(width: 0)
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var saveButton: some View {
        Button(action: saveRecord) {
            Text("保存记录")
                .font(AppFonts.body().weight(.bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(selectedItems.isEmpty ? Color.gray : AppColors.primary)
                )
                .shadow(color: AppColors.primary.opacity(selectedItems.isEmpty ? 0 : 0.3), radius: 10, y: 5)
        }
        .disabled(selectedItems.isEmpty)
    }
    
    // MARK: - Helper Properties
    
    private var sortedSelectedItems: [ClothingItem] {
        Array(selectedItems).sorted { item1, item2 in
            let z1 = itemTransforms[item1.id.uuidString]?.zIndex ?? 0
            let z2 = itemTransforms[item2.id.uuidString]?.zIndex ?? 0
            return z1 < z2
        }
    }
    
    // MARK: - Logic
    
    private func toggleSelection(_ item: ClothingItem) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            if selectedItems.contains(item) {
                selectedItems.remove(item)
            } else {
                selectedItems.insert(item)
                if itemTransforms[item.id.uuidString] == nil {
                    let id = item.id.uuidString
                    // 默认分布逻辑，避免衣服全叠在一起
                    let maxZ = itemTransforms.values.map({ $0.zIndex }).max() ?? 0
                    var initialOffset = CGSize.zero
                    if item.category == "bottom" { initialOffset = CGSize(width: 0, height: 100) }
                    else if item.category == "shoes" { initialOffset = CGSize(width: 0, height: 160) }
                    else if item.category == "top" { initialOffset = CGSize(width: 0, height: -60) }
                    else if item.category == "outer" { initialOffset = CGSize(width: 40, height: -40) }
                    
                    itemTransforms[id] = ItemTransform(offset: initialOffset, zIndex: maxZ + 1)
                }
            }
        }
    }
    
    private func saveRecord() {
        // Trigger Celebration
        HapticManager.shared.success()
        
        let center = CGPoint(x: 200, y: 600) // Rough location of the save button
        particleVM.emit(at: center, count: 50)
        
        isCelebrating = true
        
        // Wait for celebration animation to peak before closing
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            do {
                if let record = existingRecord {
                    try OutfitService.shared.updateRecord(record, date: date, note: note, items: Array(selectedItems), in: modelContext)
                } else {
                    try OutfitService.shared.createRecord(date: date, note: note, items: Array(selectedItems), in: modelContext)
                }
                if let onDismiss = onDismiss { onDismiss() } else { dismiss() }
            } catch {
                print("Error saving: \(error)")
                isCelebrating = false
            }
        }
    }
}

// MARK: - Components

struct SelectionCard: View {
    let item: ClothingItem
    let isSelected: Bool
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            // Image
            Group {
                if let path = item.imagePath, let img = ImageManager.shared.loadImage(relativePath: path) {
                    Image(platformImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Color.gray.opacity(0.1)
                    Image(systemName: "photo")
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 100, height: 100)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? AppColors.primary : Color.clear, lineWidth: 3)
            )
            
            // Checkmark
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(AppColors.primary)
                    .background(Circle().fill(Color.white))
                    .font(.system(size: 20))
                    .offset(x: 6, y: -6)
            }
        }
        .scaleEffect(isSelected ? 1.05 : 1.0)
    }
}

// MARK: - Canvas Item View (Draggable, Scalable, Rotatable)
struct CanvasItemView: View {
    let item: ClothingItem
    @Binding var transform: ItemTransform
    var animation: Namespace.ID? = nil
    var isHero: Bool = false
    var onBringToFront: () -> Void
    
    @State private var dragOffset: CGSize = .zero
    @State private var currentScale: CGFloat = 1.0
    @State private var currentRotation: Angle = .zero
    
    var body: some View {
        Group {
            // 优先使用抠除背景的图片 (Premium UX)
            if let path = item.cutoutImagePath ?? item.imagePath, let img = ImageManager.shared.loadImage(relativePath: path) {
                if isHero, let animation = animation {
                    Image(platformImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .matchedGeometryEffect(id: "thumb-\(item.id)", in: animation)
                        .frame(width: 180, height: 180)
                        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
                } else {
                    Image(platformImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 180, height: 180)
                        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
                }
            } else {
                Color.gray.opacity(0.3)
                    .frame(width: 100, height: 100)
                    .cornerRadius(12)
            }
        }
        .scaleEffect(transform.scale * currentScale)
        .rotationEffect(transform.rotation + currentRotation)
        .offset(x: transform.offset.width + dragOffset.width,
                y: transform.offset.height + dragOffset.height)
        .gesture(
            DragGesture()
                .onChanged { value in
                    dragOffset = value.translation
                }
                .onEnded { value in
                    transform.offset.width += dragOffset.width
                    transform.offset.height += dragOffset.height
                    dragOffset = .zero
                }
        )
        // SwiftUI limitation note: Simultaneous gestures can be tricky on some platforms,
        // but sequential chained gestures work well for dragging + scaling.
        .gesture(
            MagnificationGesture()
                .onChanged { value in
                    currentScale = value
                }
                .onEnded { value in
                    transform.scale *= currentScale
                    currentScale = 1.0
                }
        )
        .onTapGesture {
            withAnimation(.spring()) {
                onBringToFront()
            }
        }
        // 给图片加上一点交互响应
        .animation(.interactiveSpring(), value: dragOffset)
        .animation(.interactiveSpring(), value: currentScale)
    }
}
