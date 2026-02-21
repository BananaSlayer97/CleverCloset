//
//  ClothesListView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ClothesListView: View {
    @Environment(\.modelContext) private var modelContext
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
        case list, grid
        var displayName: String {
            switch self {
            case .list: return L10n.Closet.viewModeList
            case .grid: return L10n.Closet.viewModeGrid
            }
        }
        var icon: String { self == .list ? "list.bullet" : "square.grid.2x2" }
    }
    @State private var viewMode: ViewMode = .list
    
    var body: some View {
        ZStack {
            // Background moved to ContentView, but ensuring we don't have white background
            Color.clear
            
            FilteredList(filter: filter, selection: $selection, animation: animation, viewMode: $viewMode, onAdd: { showAddSheet = true })
                .navigationTitle("") // Hide default title to use custom header if needed, or keep standard
                .toolbar { toolbarContent }
                .searchable(text: $filter.searchText, prompt: L10n.Closet.searchPlaceholder)
        }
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
        #if os(macOS)
        ToolbarItem(placement: .navigation) {
            Text(L10n.Closet.title)
                .font(AppFonts.title(28))
                .foregroundColor(.primary)
        }
        #else
        ToolbarItem(placement: .topBarLeading) {
            Text(L10n.Closet.title)
                .font(AppFonts.title(28))
                .foregroundColor(.primary)
        }
        #endif
        
        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 16) {
                Button(action: { withAnimation(.easeInOut) { viewMode = viewMode == .list ? .grid : .list } }) {
                    Image(systemName: viewMode == .list ? "square.grid.2x2" : "list.bullet")
                        .font(AppFonts.body().weight(.medium))
                }
                .foregroundColor(AppColors.primary)
                
                Button(action: { showFilterSheet = true }) {
                    Image(systemName: filter.isFiltering ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                        .font(AppFonts.body().weight(.medium))
                }
                .foregroundColor(filter.isFiltering ? AppColors.primary : .secondary)
                
                Button(action: { showSemanticSearch = true }) {
                    Image(systemName: "sparkles")
                        .font(AppFonts.body().weight(.medium))
                        .symbolEffect(.pulse)
                }
                .foregroundColor(AppColors.primary)
                
                Menu {
                    Button(action: { showAddSheet = true }) { Label(L10n.Closet.addClothing, systemImage: "tshirt") }
                    Button(action: { showBatchImportSheet = true }) { Label(L10n.Closet.batchImport, systemImage: "square.grid.3x3") }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(AppFonts.title(22))
                        .foregroundColor(AppColors.primary)
                        .symbolEffect(.bounce, value: showAddSheet)
                }
            }
        }
    }
    
    @ViewBuilder
    private var dropOverlay: some View {
        if isTargeted {
            ZStack {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(AppFonts.title(80))
                        .foregroundStyle(AppColors.gradientPrimary)
                        .symbolEffect(.bounce.up.byLayer, options: .repeating)
                    
                    Text(L10n.Closet.releaseToImport)
                        .font(AppFonts.title(24))
                        .foregroundColor(.white)
                }
            }
            .animation(.easeInOut, value: isTargeted)
        }
    }
    
    private func loadImages(from providers: [NSItemProvider]) -> Bool {
        // Implementation remains same
        Task {
            var urls: [URL] = []
            for provider in providers {
                if let url = await provider.loadURL() { urls.append(url) }
            }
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
