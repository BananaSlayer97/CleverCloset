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
    
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var isInspectorPresented: Bool = false
    
    var body: some View {
        ZStack {
            // 全局 Atmosphere 氛围层 (Phase 13)
            MeshGradientView(primaryColor: atmosphereColor)
                .opacity(0.35)
                .blur(radius: 40)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.5), value: selectedSidebar)
            
            NavigationSplitView(columnVisibility: $columnVisibility) {
                // 侧边栏 (Phase 12 Custom)
                SidebarView(selection: $selectedSidebar)
                    .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
            } content: {
                // 主要内容列表区域
                Group {
                    switch selectedSidebar {
                    case .dashboard:
                        DashboardView(context: viewContext)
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
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        if selectedSidebar == .closet {
                            Button {
                                withAnimation(.spring()) {
                                    isInspectorPresented.toggle()
                                }
                            } label: {
                                Label("检查器", systemImage: "sidebar.right")
                            }
                        }
                    }
                }
            } detail: {
                // 详情区域 (Inspector) - 仅在衣橱模块显示
                if selectedSidebar == .closet {
                    ZStack {
                        if let item = selectedItem {
                            ClothDetailView(item: item, animation: animation)
                                .id(item.id)
                        } else {
                            ContentUnavailableView(
                                "预览中心",
                                systemImage: "sidebar.right",
                                description: Text("在列表中选择衣物以在此处查看详情")
                            )
                        }
                    }
                    .frame(minWidth: 300)
                    .background(VisualEffectView(material: .sidebar, blendingMode: .withinWindow))
                } else {
                    // 其他模块不显示 detail 区域
                    EmptyView()
                }
            }
            .accentColor(AppColors.primary)
            .inspector(isPresented: $isInspectorPresented) {
                // 占位
                EmptyView()
            }
            .overlay(alignment: .top) {
                if let message = ThemeManager.shared.toastMessage {
                    ToastView(message: message, type: ThemeManager.shared.toastType)
                        .padding(.top, 20)
                        .zIndex(100)
                }
            }
            .preferredColorScheme(ThemeManager.shared.colorScheme)
        } // 这里的 } 闭合了顶层的 ZStack
    }
    
    private var atmosphereColor: Color {
        guard let sidebar = selectedSidebar else { return AppColors.primary }
        switch sidebar {
        case .dashboard: return AppColors.primary
        case .closet: return AppColors.secondary
        case .recommendation: return .purple
        case .timeline: return .orange
        case .settings: return .gray
        }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
