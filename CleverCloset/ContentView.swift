//
//  ContentView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard, closet, recommendation, timeline, settings
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .dashboard: return L10n.Sidebar.dashboard
        case .closet: return L10n.Sidebar.closet
        case .recommendation: return L10n.Sidebar.recommendation
        case .timeline: return L10n.Sidebar.timeline
        case .settings: return L10n.Sidebar.settings
        }
    }
    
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
    
    // Cinematic Launch State
    @State private var isLaunchComplete = false
    
    var body: some View {
        ZStack {
            #if os(iOS)
            if UIDevice.current.userInterfaceIdiom == .pad {
                macOSSplitView
                    .opacity(isLaunchComplete ? 1 : 0)
            } else {
                iosTabView
                    .opacity(isLaunchComplete ? 1 : 0)
            }
            #else
            macOSSplitView
                .opacity(isLaunchComplete ? 1 : 0)
            #endif
            
            // Cinematic Launch Overlay
            if !isLaunchComplete {
                LaunchView(isLaunchComplete: $isLaunchComplete)
                    .transition(.opacity)
                    .zIndex(1000)
            }
        }
        .animation(.easeIn(duration: 0.5), value: isLaunchComplete)
    }
    
    // MARK: - iOS Layout (TabView)
    
    @ViewBuilder
    private var iosTabView: some View {
        ZStack {
            // Premium Mesh Background
            MeshGradientBackground()
                .ignoresSafeArea()
            
            // Heavier overlay to reduce visual noise and improve legibility for lists
            Rectangle()
                .fill(.regularMaterial)
                .opacity(0.8)
                .ignoresSafeArea()
            
            TabView(selection: $selectedSidebar) {
                ForEach(SidebarItem.allCases) { item in
                    NavigationStack {
                        contentView(for: item)
                    }
                    .tabItem {
                        Label(item.displayName, systemImage: item.icon)
                    }
                    .tag(Optional(item))
                }
            }
        }
        .accentColor(AppColors.primary)
        .overlay(alignment: .top) {
            if let message = ThemeManager.shared.toastMessage {
                ToastView(message: message, type: ThemeManager.shared.toastType)
                    .padding(.top, 50) // Adjust for iOS status bar
                    .zIndex(100)
            }
        }
        .onAppear {
            #if os(iOS)
            let appearance = UITabBarAppearance()
            appearance.configureWithDefaultBackground()
            appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
            #endif
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("OpenClothingItem"))) { notification in
            guard let idString = notification.object as? String,
                  let uuid = UUID(uuidString: idString) else { return }
            
            // 切换到衣橱 Tab
            selectedSidebar = .closet
            
            Task {
                var fetchedItem: ClothingItem?
                // 切换到后台进行耗时的 Fetch，避免阻塞主线程响应
                await viewContext.perform {
                    let request: NSFetchRequest<ClothingItem> = ClothingItem.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", uuid as CVarArg)
                    request.fetchLimit = 1
                    fetchedItem = try? viewContext.fetch(request).first
                }
                
                if let item = fetchedItem {
                    // 切回主线程更新 UI
                    await MainActor.run {
                        // 延迟一点以等待 Tab 切换动画
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            selectedItem = item
                        }
                    }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("OpenRecommendation"))) { _ in
            selectedSidebar = .recommendation
            // 可以在这里触发刷新动作，或者让 RecommendationView 自动处理
        }
    }
    
    // MARK: - macOS Layout (NavigationSplitView)
    
    @ViewBuilder
    private var macOSSplitView: some View {
        ZStack {
            // Premium Mesh Background
            MeshGradientBackground()
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.5), value: selectedSidebar)
            
            // Heavier overlay to reduce visual noise and improve legibility
            Rectangle()
                .fill(.regularMaterial)
                .opacity(0.7)
                .ignoresSafeArea()
            
            NavigationSplitView(columnVisibility: $columnVisibility) {
                // 侧边栏 (Phase 12 Custom)
                SidebarView(selection: $selectedSidebar)
                    .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
            } content: {
                // 主要内容列表区域
                if let item = selectedSidebar {
                    contentView(for: item)
                } else {
                    Text(L10n.Sidebar.selectCategory)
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
                                L10n.Closet.previewCenter,
                                systemImage: "sidebar.right",
                                description: Text(L10n.Closet.previewDescription)
                            )
                        }
                    }
                    .frame(minWidth: 300)
                    #if os(macOS)
                    .background(VisualEffectView(material: .sidebar, blendingMode: .withinWindow))
                    #else
                    .background(VisualEffectView(style: .systemMaterial))
                    #endif
                } else {
                    EmptyView()
                }
            }
            .accentColor(AppColors.primary)
            .inspector(isPresented: $isInspectorPresented) { EmptyView() }
            .overlay(alignment: .top) {
                if let message = ThemeManager.shared.toastMessage {
                    ToastView(message: message, type: ThemeManager.shared.toastType)
                        .padding(.top, 20)
                        .zIndex(100)
                }
            }
            .preferredColorScheme(ThemeManager.shared.colorScheme)
        }
    }
    
    // MARK: - Content Switch
    
    @ViewBuilder
    private func contentView(for item: SidebarItem) -> some View {
        switch item {
        case .dashboard:
            DashboardView(context: viewContext)
                .navigationTitle(item.displayName)
        case .closet:
            ClothesListView(selection: $selectedItem, animation: animation)
                // iOS Navigation Handling
                .navigationDestination(item: $selectedItem) { item in
                    ClothDetailView(item: item, animation: animation)
                }
                .toolbar {
                    #if os(macOS)
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            withAnimation(.spring()) { isInspectorPresented.toggle() }
                        } label: {
                            Label(L10n.General.search, systemImage: "sidebar.right") // Using General.search as placeholder for inspector label
                        }
                    }
                    #endif
                }
        case .recommendation:
            RecommendationView()
                .navigationTitle(item.displayName)
        case .timeline:
            OutfitTimelineView()
                .navigationTitle(item.displayName)
        case .settings:
            SettingsView()
                .navigationTitle(item.displayName)
        }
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
