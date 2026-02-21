//
//  ContentView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import SwiftData
import CoreSpotlight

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
    @Environment(\.modelContext) private var modelContext
    @Namespace private var animation
    @State private var selectedSidebar: SidebarItem? = .closet
    @State private var selectedItem: ClothingItem?
    
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var isInspectorPresented: Bool = false
    
    // Cinematic Launch State
    @State private var isLaunchComplete = false
    
    // Clipboard State
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var clipboardMonitor = ClipboardMonitor.shared
    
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
        .overlay(alignment: .top) {
            if clipboardMonitor.showImportPrompt, let image = clipboardMonitor.detectedImage {
                clipboardPromptView(image: image)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(2000)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                clipboardMonitor.checkClipboard()
            }
        }
        .onContinueUserActivity(CSSearchableItemActionType) { userActivity in
            if let uniqueIdentifier = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String {
                if uniqueIdentifier.hasPrefix("item_") {
                    let idString = String(uniqueIdentifier.dropFirst(5))
                    NotificationCenter.default.post(name: NSNotification.Name("OpenClothingItem"), object: idString)
                }
            }
        }
    }
    
    // MARK: - Clipboard Prompt View
    
    @ViewBuilder
    private func clipboardPromptView(image: PlatformImage) -> some View {
        HStack(spacing: 16) {
            Image(platformImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(radius: 4)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("检测到新图片")
                    .font(AppFonts.headline(16))
                    .foregroundColor(.primary)
                Text("是否一键录入衣橱？")
                    .font(AppFonts.caption())
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button("录入") {
                withAnimation { clipboardMonitor.importCurrent() }
                // Optional: navigate to BatchImport or AddClothing directly
                ThemeManager.shared.showToast("图片已加入录入队列", type: .success)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.primary)
            
            Button {
                withAnimation { clipboardMonitor.ignoreCurrent() }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(VisualEffectView(material: .sidebar, blendingMode: .withinWindow))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
        .padding(.horizontal)
        .padding(.top, 60)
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
                // Fetch the item using SwiftData
                let descriptor = FetchDescriptor<ClothingItem>(predicate: #Predicate { $0.id == uuid })
                if let item = try? modelContext.fetch(descriptor).first {
                    await MainActor.run {
                        // Delay slightly to wait for Tab switch animation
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
            DashboardView()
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
}
