//
//  OutfitTimelineView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

struct OutfitTimelineView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)],
        animation: .default)
    private var records: FetchedResults<OutfitRecord>
    
    @State private var showAddSheet = false
    @State private var selectedRecord: OutfitRecord?
    
    var body: some View {
        VStack(spacing: 0) {
            if records.isEmpty {
                emptyStateView
            } else {
                timelineList
            }
        }
        .navigationTitle("穿搭记录")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showAddSheet = true }) {
                    Label("记录穿搭", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddOutfitRecordView()
                .environment(\.managedObjectContext, viewContext)
        }
        .sheet(item: $selectedRecord) { record in
            AddOutfitRecordView(existingRecord: record)
                .environment(\.managedObjectContext, viewContext)
        }
    }
    
    // MARK: - 空状态
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            
            Text("还没有穿搭记录")
                .font(.title2)
                .foregroundColor(.secondary)
            
            Text("点击右上角的 + 按钮记录今日穿搭")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Button("开始记录") {
                showAddSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - 时间轴列表
    
    private var timelineList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(groupedRecords, id: \.0) { month, monthRecords in
                    Section {
                        ForEach(monthRecords) { record in
                            OutfitRecordRow(record: record, context: viewContext)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedRecord = record
                                }
                                .contextMenu {
                                    Button("编辑") {
                                        selectedRecord = record
                                    }
                                    Button("删除", role: .destructive) {
                                        deleteRecord(record)
                                    }
                                }
                        }
                    } header: {
                        HStack {
                            Text(month)
                                .font(.headline)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color(NSColor.windowBackgroundColor))
                    }
                }
            }
            .padding(.vertical)
        }
    }
    
    // MARK: - 按月分组
    
    private var groupedRecords: [(String, [OutfitRecord])] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月"
        formatter.locale = Locale(identifier: "zh_CN")
        
        var groups: [String: [OutfitRecord]] = [:]
        var orderedKeys: [String] = []
        
        for record in records {
            guard let date = record.date else { continue }
            let key = formatter.string(from: date)
            if groups[key] == nil {
                groups[key] = []
                orderedKeys.append(key)
            }
            groups[key]?.append(record)
        }
        
        return orderedKeys.map { ($0, groups[$0] ?? []) }
    }
    
    private func deleteRecord(_ record: OutfitRecord) {
        viewContext.delete(record)
        try? viewContext.save()
    }
}

// MARK: - 穿搭记录行

struct OutfitRecordRow: View {
    let record: OutfitRecord
    let context: NSManagedObjectContext
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 日期标签
            VStack(spacing: 2) {
                Text(dayText)
                    .font(.title2)
                    .fontWeight(.bold)
                Text(record.weekdayText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(width: 50)
            
            // 时间轴线
            VStack(spacing: 0) {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 12, height: 12)
                Rectangle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 2)
            }
            
            // 内容
            VStack(alignment: .leading, spacing: 8) {
                // 衣物缩略图
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(clothingItems, id: \.self) { item in
                            SmallThumbnail(item: item)
                        }
                    }
                }
                
                // 备注
                if let note = record.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                // 衣物数量
                Text("\(record.itemIDs.count) 件衣物")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
            
            Spacer()
        }
        .padding(.horizontal)
        .frame(minHeight: 100)
    }
    
    private var dayText: String {
        guard let date = record.date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
    
    private var clothingItems: [ClothingItem] {
        record.fetchClothingItems(in: context)
    }
}

// MARK: - 小缩略图

struct SmallThumbnail: View {
    let item: ClothingItem
    
    var body: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "tshirt")
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: 50, height: 50)
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(6)
        .clipped()
    }
}

#Preview {
    OutfitTimelineView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
