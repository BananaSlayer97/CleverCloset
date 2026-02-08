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
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)], animation: .default)
    private var records: FetchedResults<OutfitRecord>
    
    @State private var showAddSheet = false
    @State private var selectedRecord: OutfitRecord?
    
    var body: some View {
        VStack(spacing: 0) {
            if records.isEmpty {
                EmptyStateView(
                    icon: "calendar.badge.plus",
                    title: "还没有穿搭记录",
                    description: "记录每天的穿搭，回顾你的时尚历程",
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
                Button(action: { showAddSheet = true }) { Label("记录穿搭", systemImage: "plus") }
                    .buttonStyle(.borderedProminent).tint(AppColors.primary)
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddOutfitRecordView().environment(\.managedObjectContext, viewContext)
        }
        .sheet(item: $selectedRecord) { record in
            AddOutfitRecordView(existingRecord: record).environment(\.managedObjectContext, viewContext)
        }
    }
    
    // MARK: - Subviews
    
    private var timelineList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(groupedRecords, id: \.0) { month, monthRecords in
                    Section(header: sectionHeader(month: month, count: monthRecords.count)) {
                        ForEach(monthRecords) { record in
                            EnhancedOutfitRecordRow(record: record, context: viewContext)
                                .contentShape(Rectangle())
                                .onTapGesture { selectedRecord = record }
                                .contextMenu {
                                    Button { selectedRecord = record } label: { Label("编辑", systemImage: "pencil") }
                                    Button(role: .destructive) { deleteRecord(record) } label: { Label("删除", systemImage: "trash") }
                                }
                        }
                    }
                }
            }.padding(.vertical)
        }
    }
    
    private func sectionHeader(month: String, count: Int) -> some View {
        HStack {
            Text(month).font(AppFonts.headline()).foregroundColor(.secondary)
            Spacer()
            Text("\(count) 条记录").font(AppFonts.caption()).foregroundColor(.secondary)
        }
        .padding(.horizontal, 24).padding(.vertical, 12).background(.ultraThinMaterial)
    }
    
    // MARK: - Logic
    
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

#Preview {
    OutfitTimelineView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
