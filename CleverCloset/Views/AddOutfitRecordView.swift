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
    
    // 选中的衣物 ID
    @State private var selectedItemIDs: Set<UUID> = []
    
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
            _selectedItemIDs = State(initialValue: Set(record.itemIDs.compactMap { UUID(uuidString: $0) }))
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
            .disabled(selectedItemIDs.isEmpty)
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
                                    isSelected: selectedItemIDs.contains(item.id ?? UUID())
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
                Text("\(selectedItemIDs.count) 件")
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            .padding(.top)
            
            if selectedItemIDs.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "tshirt")
                        .font(.system(size: 48))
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
                        ForEach(selectedItems, id: \.self) { item in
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
    
    private var selectedItems: [ClothingItem] {
        allItems.filter { item in
            guard let id = item.id else { return false }
            return selectedItemIDs.contains(id)
        }
    }
    
    private func toggleSelection(_ item: ClothingItem) {
        guard let id = item.id else { return }
        if selectedItemIDs.contains(id) {
            selectedItemIDs.remove(id)
        } else {
            selectedItemIDs.insert(id)
        }
    }
    
    private func saveRecord() {
        let record = existingRecord ?? OutfitRecord.create(in: viewContext)
        record.date = date
        record.note = note.isEmpty ? nil : note
        record.itemIDs = selectedItemIDs.map { $0.uuidString }
        
        // 更新衣物的穿着统计
        for item in selectedItems {
            item.wearCount += 1
            item.lastWornAt = date
        }
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("保存失败: \(error)")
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
                    .foregroundColor(isSelected ? .blue : .secondary)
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
                        .foregroundColor(.red)
                        .background(Color.white.clipShape(Circle()))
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

#Preview {
    AddOutfitRecordView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
