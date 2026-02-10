//
//  ClothesListView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct ClothesListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var filter = ClothingFilter()
    @Binding var selection: ClothingItem?
    var animation: Namespace.ID
    
    @State private var showAddSheet = false
    @State private var showBatchImportSheet = false
    @State private var showFilterSheet = false
    @State private var showSemanticSearch = false
    @State private var semanticQuery = ""
    @State private var isTargeted = false
    
    enum ViewMode: String, CaseIterable {
        case list = "列表", grid = "网格"
        var icon: String { self == .list ? "list.bullet" : "square.grid.2x2" }
    }
    @State private var viewMode: ViewMode = .list
    
    var body: some View {
        FilteredList(filter: filter, selection: $selection, animation: animation, viewMode: $viewMode, onAdd: { showAddSheet = true })
            .navigationTitle("衣橱")
            .searchable(text: $filter.searchText, prompt: "搜索品牌、类别...")
            .toolbar { toolbarContent }
            .sheet(isPresented: $showAddSheet) { AddClothingView() }
            .sheet(isPresented: $showBatchImportSheet) { BatchImportView() }
            .sheet(isPresented: $showFilterSheet) { FilterSheetView(filter: filter) }
            .sheet(isPresented: $showSemanticSearch) {
                SemanticSearchSheet(query: $semanticQuery) { filter.applySemanticFilter($0) }
            }
            .onDrop(of: [.image, .fileURL], isTargeted: $isTargeted) { loadImages(from: $0) }
            .overlay { dropOverlay }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            HStack {
                Button(action: { showFilterSheet = true }) {
                    Label("筛选", systemImage: filter.isFiltering ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                }.foregroundColor(filter.isFiltering ? AppColors.primary : .secondary)
                
                Button(action: { showSemanticSearch = true }) {
                    Image(systemName: "sparkles")
                }.foregroundColor(AppColors.primary)
                
                Button(action: { withAnimation(AppAnimations.smooth) { viewMode = viewMode == .list ? .grid : .list } }) {
                    Image(systemName: viewMode.icon)
                }.foregroundColor(.secondary)
                
                Menu {
                    Button(action: { showAddSheet = true }) { Label("添加一件", systemImage: "tshirt") }
                    Button(action: { showBatchImportSheet = true }) { Label("批量导入", systemImage: "square.grid.3x3") }
                } label: { Label("添加衣服", systemImage: "plus") }
                .tint(AppColors.primary)
            }
        }
    }
    
    @ViewBuilder
    private var dropOverlay: some View {
        if isTargeted {
            ZStack {
                Color.primary.opacity(0.1)
                VStack {
                    Image(systemName: "arrow.down.circle").font(.system(size: 60))
                    Text("松手开始批量导入").font(.title)
                }.foregroundColor(.secondary)
            }.allowsHitTesting(false)
        }
    }
    
    private func loadImages(from providers: [NSItemProvider]) -> Bool {
        Task {
            var urls: [URL] = []
            for provider in providers { if let url = await provider.loadURL() { urls.append(url) } }
            if !urls.isEmpty {
                await MainActor.run {
                    BatchAddingService.shared.addImages(from: urls)
                    showBatchImportSheet = true
                }
            }
        }
        return true
    }
}
