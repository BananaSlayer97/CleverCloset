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
            headerView.padding().background(Color(NSColor.windowBackgroundColor))
            Divider()
            HSplitView {
                clothingSelectionView.frame(minWidth: 300)
                selectedItemsPreview.frame(minWidth: 200)
            }
        }
        .frame(minWidth: 700, minHeight: 500)
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
            Spacer()
            VStack(spacing: 4) {
                Text(existingRecord == nil ? "记录今日穿搭" : "编辑穿搭记录").font(.headline)
                DatePicker("", selection: $date, displayedComponents: .date).labelsHidden()
            }
            Spacer()
            Button("保存") { saveRecord() }.keyboardShortcut(.defaultAction).disabled(selectedItems.isEmpty)
        }
    }
    
    private var clothingSelectionView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选择今日穿着").font(.headline).padding(.horizontal).padding(.top)
            List {
                ForEach(ClothingCategory.allCases, id: \.identifier) { category in
                    let categoryItems = allItems.filter { $0.category == category.identifier }
                    if !categoryItems.isEmpty {
                        Section(category.rawValue) {
                            ForEach(categoryItems) { item in
                                ClothingSelectionRow(item: item, isSelected: selectedItems.contains(item)) {
                                    toggleSelection(item)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var selectedItemsPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("已选择").font(.headline)
                Spacer()
                Text("\(selectedItems.count) 件").foregroundColor(.secondary)
            }.padding(.horizontal).padding(.top)
            
            if selectedItems.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "tshirt").font(.largeTitle).foregroundColor(.secondary)
                    Text("点击左侧衣物添加").font(.caption).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                        ForEach(Array(selectedItems)) { item in
                            SelectedItemCell(item: item) { toggleSelection(item) }
                        }
                    }.padding()
                }
            }
            
            // 备注输入
            VStack(alignment: .leading, spacing: 4) {
                Text("备注").font(.caption).foregroundColor(.secondary)
                TextField("可选：今天的心情或场合", text: $note).textFieldStyle(.roundedBorder)
            }.padding()
        }
        .background(Color(NSColor.controlBackgroundColor))
    }
    
    // MARK: - Logic
    
    private func toggleSelection(_ item: ClothingItem) {
        if selectedItems.contains(item) { selectedItems.remove(item) }
        else { selectedItems.insert(item) }
    }
    
    private func saveRecord() {
        do {
            if let record = existingRecord {
                try OutfitService.shared.updateRecord(record, date: date, note: note, items: Array(selectedItems), in: viewContext)
            } else {
                try OutfitService.shared.createRecord(date: date, note: note, items: Array(selectedItems), in: viewContext)
            }
            dismiss()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: "保存穿搭记录")
        }
    }
}
