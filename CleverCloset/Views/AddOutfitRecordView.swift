//
//  AddOutfitRecordView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - Redesigned Add Outfit View
struct AddOutfitRecordView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    // Core Data Fetch
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.category, ascending: true)],
        animation: .default)
    private var allItems: FetchedResults<ClothingItem>
    
    // State
    @State private var selectedItems: Set<ClothingItem> = []
    @State private var date = Date()
    @State private var note = ""
    @State private var selectedCategory: ClothingCategory = .top // 当前聚焦的分类
    @StateObject private var particleVM = ParticleViewModel()
    @State private var isCelebrating = false
    
    // Existing Record (Edit Mode)
    var existingRecord: OutfitRecord?
    
    init(existingRecord: OutfitRecord? = nil) {
        self.existingRecord = existingRecord
        if let record = existingRecord {
            _date = State(initialValue: record.date ?? Date())
            _note = State(initialValue: record.note ?? "")
            if let items = record.items as? Set<ClothingItem> {
                _selectedItems = State(initialValue: items)
            }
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
            Button("取消") { dismiss() }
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
                    .frame(height: 300)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )
                
                if selectedItems.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tshirt")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("点击下方衣物添加")
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                    }
                } else {
                    // Smart Layout: 简单的垂直堆叠 + 微调
                    // 这里可以用 GeometryReader 做更复杂的拼贴，暂用 ZStack + Offset 模拟
                    // 上衣在上，裤子在下，外套覆盖
                    ZStack {
                        // Bottoms
                        ForEach(Array(selectedItems.filter { $0.category == "bottom" })) { item in
                            previewImage(for: item)
                                .offset(y: 80)
                        }
                        
                        // Tops
                        ForEach(Array(selectedItems.filter { $0.category == "top" })) { item in
                            previewImage(for: item)
                                .offset(y: -50)
                        }
                         // Dresses
                        ForEach(Array(selectedItems.filter { $0.category == "dress" })) { item in
                            previewImage(for: item)
                                .offset(y: 0)
                        }
                        
                        // Outers
                        ForEach(Array(selectedItems.filter { $0.category == "outer" })) { item in
                            previewImage(for: item)
                                .offset(x: 60, y: -40) // 挂在旁边
                                .scaleEffect(0.9)
                        }
                        
                        // Shoes
                         ForEach(Array(selectedItems.filter { $0.category == "shoes" })) { item in
                            previewImage(for: item)
                                .offset(y: 180)
                                .scaleEffect(0.8)
                        }
                    }
                }
            }
            .padding(.horizontal)
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
            
            // Note Field
            TextField("输入备注 (如: 约会, 商务, 心情不错...)", text: $note)
                .textFieldStyle(PlainTextFieldStyle())
                .padding()
                .background(Color.white.opacity(0.5))
                .cornerRadius(12)
                .padding(.horizontal)
        }
    }
    
    private func previewImage(for item: ClothingItem) -> some View {
        Group {
            if let path = item.imagePath, let img = ImageManager.shared.loadImage(relativePath: path) {
                Image(platformImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 150, height: 150)
            } else {
                Color.gray.opacity(0.3)
                    .frame(width: 100, height: 100)
            }
        }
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
    
    // MARK: - Logic
    
    private func toggleSelection(_ item: ClothingItem) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            if selectedItems.contains(item) {
                selectedItems.remove(item)
            } else {
                // 相同类别单选逻辑 (可选)
                // if let category = item.category {
                //    let sameCategory = selectedItems.filter { $0.category == category }
                //    selectedItems.subtract(sameCategory)
                // }
                selectedItems.insert(item)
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
                    try OutfitService.shared.updateRecord(record, date: date, note: note, items: Array(selectedItems), in: viewContext)
                } else {
                    try OutfitService.shared.createRecord(date: date, note: note, items: Array(selectedItems), in: viewContext)
                }
                dismiss()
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
