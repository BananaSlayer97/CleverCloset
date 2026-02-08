    //
//  ContentView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard = "数据概览"
    case closet = "衣橱"
    case recommendation = "穿搭推荐"
    case timeline = "穿搭记录"
    case settings = "设置"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .dashboard: return "chart.bar"
        case .closet: return "tshirt"
        case .recommendation: return "sparkles"
        case .timeline: return "calendar"
        case .settings: return "gearshape"
        }
    }
}

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Namespace private var animation
    @State private var selectedSidebar: SidebarItem? = .closet
    @State private var selectedItem: ClothingItem?
    
    @StateObject private var clipboardMonitor = ClipboardMonitor.shared
    @State private var showBatchImportSheet = false
    
    var body: some View {
        NavigationSplitView {
            // ... (侧边栏保持不变)
            List(SidebarItem.allCases, selection: $selectedSidebar) { item in
                NavigationLink(value: item) {
                    Label(item.rawValue, systemImage: item.icon)
                }
            }
            .navigationTitle("CleverCloset")
            .listStyle(.sidebar)
        } content: {
            // 内容区域
            switch selectedSidebar {
            case .dashboard:
                DashboardView()
            case .closet:
                ClothesListView(selection: $selectedItem, animation: animation)
            case .recommendation:
                RecommendationView()
            case .timeline:
                OutfitTimelineView()
            case .settings:
                SettingsView()
            case .none:
                Text("选择一个分类")
            }
        } detail: {
            // 详情区域
            switch selectedSidebar {
            case .dashboard, .recommendation, .settings:
                EmptyView()
            case .closet:
                if let item = selectedItem {
                    ClothDetailView(item: item, animation: animation)
                        .id(item.id) // 强制重置视图以触发动画
                } else {
                    ContentUnavailableView(
                        "选择一件衣服",
                        systemImage: "tshirt",
                        description: Text("从列表中选择一件衣服查看详情")
                    )
                }
            case .timeline:
                // ... (保持不变)
                ContentUnavailableView(
                    "穿搭记录",
                    systemImage: "calendar",
                    description: Text("点击左侧记录查看详情")
                )
            case .none:
                EmptyView()
            }
        }
        .overlay(alignment: .top) {
            if let message = ThemeManager.shared.toastMessage {
                ToastView(message: message, type: ThemeManager.shared.toastType)
                    .padding(.top, 20)
                    .zIndex(100)
            }
        }
        .preferredColorScheme(ThemeManager.shared.colorScheme)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            ClipboardMonitor.shared.checkClipboard()
        }
        .sheet(isPresented: $showBatchImportSheet) {
            BatchImportView()
        }
        .alert("检测到新图片", isPresented: $clipboardMonitor.showImportPrompt) {
            Button("导入") {
                clipboardMonitor.importCurrent()
                showBatchImportSheet = true
            }
            Button("忽略", role: .cancel) {
                clipboardMonitor.ignoreCurrent()
            }
        } message: {
            if let image = clipboardMonitor.detectedImage {
                Text("剪贴板中有一张图片，是否添加到批量导入队列？")
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
