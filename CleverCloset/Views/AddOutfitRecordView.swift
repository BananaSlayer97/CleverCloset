//
//  AddOutfitRecordView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

struct AddOutfitRecordView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    // 所有衣物
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.category, ascending: true)],
        animation: .default)
    private var allItems: FetchedResults<ClothingItem>
    
    // 选中的衣物
    @State private var selectedItems: Set<ClothingItem> = []
    
    // 日期和备注
    @State private var date = Date()
    @State private var note = ""
    
    // 编辑模式（用于编辑已有记录）
    var existingRecord: OutfitRecord?
    
    init(existingRecord: OutfitRecord? = nil) {
        self.existingRecord = existingRecord
        if let record = existingRecord {
            _date = State(initialValue: record.date ?? Date())
            _note = State(initialValue: record.note ?? "")
            // 从 Core Data set 初始化
            if let items = record.items as? Set<ClothingItem> {
                _selectedItems = State(initialValue: items)
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            headerView
            
            Divider()
            
            // 内容区域
            HSplitView {
                // 左侧：衣物选择
                clothingSelectionView
                    .frame(minWidth: 300)
                
                // 右侧：已选择的衣物预览
                selectedItemsPreview
                    .frame(minWidth: 200)
            }
        }
        .frame(minWidth: 700, minHeight: 500)
    }
    
    // MARK: - 标题栏
    
    private var headerView: some View {
        HStack {
            Button("取消") {
                dismiss()
            }
            .keyboardShortcut(.cancelAction)
            
            Spacer()
            
            VStack(spacing: 4) {
                Text(existingRecord == nil ? "记录今日穿搭" : "编辑穿搭记录")
                    .font(.headline)
                
                DatePicker("", selection: $date, displayedComponents: .date)
                    .labelsHidden()
            }
            
            Spacer()
            
            Button("保存") {
                saveRecord()
            }
            .keyboardShortcut(.defaultAction)
            .disabled(selectedItems.isEmpty)
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    // MARK: - 衣物选择区域
    
    private var clothingSelectionView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选择今日穿着")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top)
            
            // 按类别分组显示
            List {
                ForEach(ClothingCategory.allCases, id: \.identifier) { category in
                    let categoryItems = allItems.filter { $0.category == category.identifier }
                    if !categoryItems.isEmpty {
                        Section(category.rawValue) {
                            ForEach(categoryItems) { item in
                                ClothingSelectionRow(
                                    item: item,
                                    isSelected: selectedItems.contains(item)
                                ) {
                                    toggleSelection(item)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - 已选择预览
    
    private var selectedItemsPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("已选择")
                    .font(.headline)
                Spacer()
                Text("\(selectedItems.count) 件")
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            .padding(.top)
            
            if selectedItems.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "tshirt")
                    /*.font(.system(size: 48))*/ // SwiftUI macOS bug with system font sizing sometimes
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("点击左侧衣物添加")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                        ForEach(Array(selectedItems)) { item in
                            SelectedItemCell(item: item) {
                                toggleSelection(item)
                            }
                        }
                    }
                    .padding()
                }
            }
            
            // 备注输入
            VStack(alignment: .leading, spacing: 4) {
                Text("备注")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("可选：今天的心情或场合", text: $note)
                    .textFieldStyle(.roundedBorder)
            }
            .padding()
        }
        .background(Color(NSColor.controlBackgroundColor))
    }
    
    // MARK: - 辅助
    
    private func toggleSelection(_ item: ClothingItem) {
        if selectedItems.contains(item) {
            selectedItems.remove(item)
        } else {
            selectedItems.insert(item)
        }
    }
    
    private func saveRecord() {
        let record = existingRecord ?? OutfitRecord.create(in: viewContext)
        record.date = date
        record.note = note.isEmpty ? nil : note
        
        // 更新衣物关系
        // 先移除旧的 (如果是编辑) - 其实不用显式移除，直接覆盖关系即可?
        // Set relationship
        record.items = selectedItems as NSSet
        
        // 更新衣物的穿着统计 (如果是新建记录)
        // 注意：如果是编辑记录，统计逻辑会比较复杂（比如移除了一件衣服，要减去次数吗？）
        // 为简单起见，且这只是 V1，我们只在新建时增加计数。
        // 或者：每次保存时， recalculated wear count? No, that's expensive.
        // Let's just create new logic for now: only increment if new record.
        
        if existingRecord == nil {
            for item in selectedItems {
                item.recordWear()
            }
        }
        // 如果是编辑，逻辑比较复杂（需要比较 diff），暂不处理统计数据的回滚。
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: "保存穿搭记录")
        }
    }
}

// MARK: - 衣物选择行

struct ClothingSelectionRow: View {
    let item: ClothingItem
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // 缩略图
                ClothingThumbnailView(item: item)
                
                // 信息
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.categoryEnum?.rawValue ?? "未分类")
                        .font(.subheadline)
                    if let subCategory = item.subCategory {
                        Text(subCategory)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // 选中标记
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? AppColors.primary : .secondary)
                    .font(.title2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 已选择衣物单元格

struct SelectedItemCell: View {
    let item: ClothingItem
    let onRemove: () -> Void
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                if let imagePath = item.imagePath,
                   let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 70, height: 70)
                        .cornerRadius(8)
                        .clipped()
                } else {
                    Image(systemName: "tshirt")
                        .font(.title)
                        .frame(width: 70, height: 70)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(8)
                }
                
                // 移除按钮
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .red) // White toggle, Red background
                        .font(.system(size: 16))
                        .background(Circle().fill(.red).frame(width: 14, height: 14)) // extra background just in case
                }
                .buttonStyle(.plain)
                .offset(x: 5, y: -5)
            }
            
            Text(item.categoryEnum?.rawValue ?? "")
                .font(.caption2)
                .lineLimit(1)
        }
    }
}
