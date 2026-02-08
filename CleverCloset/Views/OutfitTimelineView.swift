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
                EmptyStateView(
                    icon: "calendar.badge.plus",
                    title: "还没有穿搭记录",
                    description: "记录每天的穿搭,回顾你的时尚历程",
                    actionTitle: "开始记录",
                    action: { showAddSheet = true }
                )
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
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primary)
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
    
    // MARK: - 时间轴列表
    
    private var timelineList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(groupedRecords, id: \.0) { month, monthRecords in
                    Section {
                        ForEach(monthRecords) { record in
                            EnhancedOutfitRecordRow(record: record, context: viewContext)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedRecord = record
                                }
                                .contextMenu {
                                    Button {
                                        selectedRecord = record
                                    } label: {
                                        Label("编辑", systemImage: "pencil")
                                    }
                                    Button(role: .destructive) {
                                        deleteRecord(record)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                        }
                    } header: {
                        HStack {
                            Text(month)
                                .font(AppFonts.headline())
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(monthRecords.count) 条记录")
                                .font(AppFonts.caption())
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial)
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
        withAnimation {
            viewContext.delete(record)
            try? viewContext.save()
        }
    }
}

// MARK: - 增强版穿搭记录行

struct EnhancedOutfitRecordRow: View {
    let record: OutfitRecord
    let context: NSManagedObjectContext
    
    @State private var isHovered = false
    @State private var appeared = false
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 日期标签
            VStack(spacing: 4) {
                Text(dayText)
                    .font(AppFonts.title(24))
                    .foregroundStyle(AppColors.gradientPrimary)
                Text(record.weekdayText)
                    .font(AppFonts.caption())
                    .foregroundColor(.secondary)
            }
            .frame(width: 50)
            
            // 时间轴线
            VStack(spacing: 0) {
                Circle()
                    .fill(AppColors.gradientPrimary)
                    .frame(width: 14, height: 14)
                    .shadow(color: AppColors.primary.opacity(0.3), radius: 4, x: 0, y: 2)
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [AppColors.primary.opacity(0.5), AppColors.primary.opacity(0.1)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 2)
            }
            
            // 内容卡片
            VStack(alignment: .leading, spacing: 12) {
                // 衣物缩略图
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(clothingItems, id: \.self) { item in
                            EnhancedSmallThumbnail(item: item)
                        }
                    }
                }
                
                // 备注
                if let note = record.note, !note.isEmpty {
                    Text(note)
                        .font(AppFonts.body())
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(8)
                }
                
                // 统计信息
                HStack(spacing: 12) {
                    Label("\(record.itemIDs.count) 件", systemImage: "tshirt")
                    if isToday {
                        Text("今天")
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(AppColors.gradientSecondary)
                            .cornerRadius(4)
                            .foregroundColor(.white)
                    }
                }
                .font(AppFonts.caption())
                .foregroundColor(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isHovered ? Color.primary.opacity(0.03) : .clear)
            .background(.ultraThinMaterial)
            .cornerRadius(16)
            .shadow(color: .black.opacity(isHovered ? 0.08 : 0.03), radius: isHovered ? 12 : 6, x: 0, y: isHovered ? 6 : 3)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
        .opacity(appeared ? 1 : 0)
        .offset(x: appeared ? 0 : -20)
        .onAppear {
            withAnimation(AppAnimations.smooth.delay(0.05)) {
                appeared = true
            }
        }
        .onHover { hovering in
            withAnimation(AppAnimations.quick) {
                isHovered = hovering
            }
        }
    }
    
    private var dayText: String {
        guard let date = record.date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
    
    private var isToday: Bool {
        guard let date = record.date else { return false }
        return Calendar.current.isDateInToday(date)
    }
    
    private var clothingItems: [ClothingItem] {
        record.fetchClothingItems(in: context)
    }
}

// MARK: - 增强版小缩略图

struct EnhancedSmallThumbnail: View {
    let item: ClothingItem
    
    @State private var isHovered = false
    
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
        .frame(width: 56, height: 56)
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(10)
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isHovered ? AppColors.primary : Color.clear, lineWidth: 2)
        )
        .scaleEffect(isHovered ? 1.08 : 1.0)
        .animation(AppAnimations.quick, value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#Preview {
    OutfitTimelineView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
