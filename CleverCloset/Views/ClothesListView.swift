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
    @State private var showBatchImportSheet = false // 批量导入 sheet
    @State private var showFilterSheet = false
    @State private var selectedImageForAdd: NSImage?
    
    @State private var isTargeted = false // 拖拽状态
    
    var body: some View {
        Group {
            FilteredList(filter: filter, selection: $selection, animation: animation)
        }
        .navigationTitle("衣橱")
        .searchable(text: $filter.searchText, prompt: "搜索品牌、类别...")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HStack {
                    Button(action: { showFilterSheet = true }) {
                        Label("筛选", systemImage: filter.isFiltering ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                    .foregroundColor(filter.isFiltering ? AppColors.primary : .secondary)
                    
                    // 添加菜单
                    Menu {
                        Button {
                            addItem()
                        } label: {
                            Label("添加一件", systemImage: "tshirt")
                        }
                        
                        Button {
                            showBatchImportSheet = true
                        } label: {
                            Label("批量导入", systemImage: "square.grid.3x3")
                        }
                    } label: {
                        Label("添加衣服", systemImage: "plus")
                    }
                    .menuStyle(.borderedButton)
                    .tint(AppColors.primary)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddClothingView(initialImage: selectedImageForAdd)
                .onDisappear {
                    selectedImageForAdd = nil
                }
        }
        .sheet(isPresented: $showBatchImportSheet) {
            BatchImportView()
        }
        .sheet(isPresented: $showFilterSheet) {
            FilterSheetView(filter: filter)
        }
        // 拖拽支持
        .onDrop(of: [.image, .fileURL], isTargeted: $isTargeted) { providers in
            loadImages(from: providers)
            return true
        }
        .overlay {
            if isTargeted {
                ZStack {
                    Color.primary.opacity(0.1)
                    VStack {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 60))
                        Text("松手开始批量导入")
                            .font(.title)
                    }
                    .foregroundColor(.secondary)
                }
                .allowsHitTesting(false)
            }
        }
    }
    
    // MARK: - 添加衣服
    
    private func addItem() {
        // 直接弹出添加表单,在表单内选择图片
        selectedImageForAdd = nil
        showAddSheet = true
    }
    
    private func loadImages(from providers: [NSItemProvider]) {
        Task {
            var urls: [URL] = []
            for provider in providers {
                if let url = await provider.loadURL() {
                    urls.append(url)
                }
            }
            
            if !urls.isEmpty {
                await MainActor.run {
                    BatchAddingService.shared.addImages(from: urls)
                    showBatchImportSheet = true
                }
            }
        }
    }
}

struct FilteredList: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var filter: ClothingFilter
    @Binding var selection: ClothingItem?
    var animation: Namespace.ID
    
    @FetchRequest private var clothItems: FetchedResults<ClothingItem>
    
    init(filter: ClothingFilter, selection: Binding<ClothingItem?>, animation: Namespace.ID) {
        self.filter = filter
        self._selection = selection
        self.animation = animation
        
        _clothItems = FetchRequest<ClothingItem>(
            sortDescriptors: filter.sortDescriptors,
            predicate: filter.predicate,
            animation: .default
        )
    }
    
    @State private var weatherCondition: WeatherCondition?
    
    var body: some View {
        VStack(spacing: 0) {
            // 快速过滤栏
            QuickFilterBar(filter: filter)
                .divider()
            
            Group {
                if clothItems.isEmpty {
                    if filter.isFiltering {
                        ContentUnavailableView.search(text: filter.searchText)
                    } else {
                        EmptyStateView(
                            icon: "tshirt.fill",
                            title: emptyStateTitle,
                            description: emptyStateDescription,
                            actionTitle: "添加第一件衣服",
                            action: {
                                // Action handled by parent via toolbar
                            }
                        )
                    }
                } else {
                    List(selection: $selection) {
                        ForEach(clothItems) { item in
                            NavigationLink(value: item) {
                                EnhancedClothingRow(item: item, animation: animation)
                            }
                        }
                        .onDelete(perform: deleteItems)
                    }
                }
            }
        }
        .task {
            let weather = await OutfitRecommendationService.shared.getCurrentWeather()
            withAnimation {
                weatherCondition = weather.condition
            }
        }
    }
    
    // MARK: - 动态文案逻辑
    
    private var emptyStateTitle: String {
        guard let condition = weatherCondition else { return "衣橱还是空的" }
        switch condition {
        case .sunny: return "今天阳光明媚 ☀️"
        case .rainy: return "外面正在下雨 🌧️"
        case .cloudy: return "今天是阴天 ☁️"
        case .snowy: return "外面下雪了 ❄️"
        case .windy: return "今天风很大 💨"
        }
    }
    
    private var emptyStateDescription: String {
        guard let condition = weatherCondition else { return "添加衣服,开始管理你的衣橱" }
        switch condition {
        case .sunny: return "正是展示新搭的好时机，快来添加你的第一件单品吧！"
        case .rainy: return "下雨天也要心情美美，添加一些防水透气的单品吧。"
        case .cloudy: return "阴天适合舒适的穿搭，快来完善你的基础单品库。"
        default: return "添加你的心爱单品，让 CleverCloset 为你分担忧愁。"
        }
    }
    
    private func deleteItems(offsets: IndexSet) {
        withAnimation(AppAnimations.smooth) {
            offsets.map { clothItems[$0] }.forEach { item in
                if let imagePath = item.imagePath {
                    ImageManager.shared.deleteImage(relativePath: imagePath)
                }
                viewContext.delete(item)
            }
            try? viewContext.save()
        }
    }
}

// MARK: - 增强版衣物行

struct EnhancedClothingRow: View {
    let item: ClothingItem
    var animation: Namespace.ID
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 16) {
            // 缩略图
            ClothingThumbnailView(item: item, animation: animation)
            
            // 信息区域
            VStack(alignment: .leading, spacing: 8) {
                // 标题行
                HStack(spacing: 8) {
                    Text(item.categoryEnum?.rawValue ?? "未分类")
                        .font(AppFonts.headline())
                        .foregroundColor(.primary)
                    
                    if let subCategory = item.subCategory, !subCategory.isEmpty {
                        Text("·")
                            .foregroundColor(.secondary)
                        Text(subCategory)
                            .font(AppFonts.body())
                            .foregroundColor(.secondary)
                    }
                }
                
                // 颜色圆点和品牌
                HStack(spacing: 12) {
                    // 真实颜色圆点
                    if !item.colors.isEmpty {
                        HStack(spacing: -4) {
                            ForEach(item.colors.prefix(4), id: \.self) { colorId in
                                Circle()
                                    .fill(ColorMapping.color(for: colorId))
                                    .frame(width: 16, height: 16)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                                    )
                                    .shadow(color: ColorMapping.color(for: colorId).opacity(0.3), radius: 2, x: 0, y: 1)
                            }
                            if item.colors.count > 4 {
                                Text("+\(item.colors.count - 4)")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 6)
                            }
                        }
                    }
                    
                    // 品牌
                    if let brand = item.brand, !brand.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "tag.fill")
                                .font(.system(size: 9))
                            Text(brand)
                        }
                        .font(AppFonts.caption())
                        .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // 穿着次数徽章
                    if item.wearCount > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                            Text("\(item.wearCount)")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(.orange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.orange.opacity(0.15))
                        )
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isHovered ? Color.primary.opacity(0.04) : Color.clear)
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(AppAnimations.quick, value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .contextMenu {
            Button {
                recordQuickWear()
            } label: {
                Label("记录今日穿着", systemImage: "plus.circle")
            }
            
            Divider()
            
            Button {
                copyInfo()
            } label: {
                Label("复制详细信息", systemImage: "doc.on.doc")
            }
            
            Divider()
            
            Button(role: .destructive) {
                deleteItem()
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
    
    // MARK: - 快捷操作逻辑
    
    private func recordQuickWear() {
        withAnimation {
            item.recordWear()
            try? item.managedObjectContext?.save()
            ThemeManager.shared.showToast("已成功记录一次穿着 ✨", type: .success)
        }
    }
    
    private func copyInfo() {
        let info = """
        类别: \(item.categoryEnum?.rawValue ?? "未分类")
        品牌: \(item.brand ?? "未知")
        材质: \(item.materials.joined(separator: ", "))
        价格: ¥\(item.price)
        """
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(info, forType: .string)
        ThemeManager.shared.showToast("已复制到剪贴板", type: .info)
    }
    
    private func deleteItem() {
        // 实际删除逻辑通常在父视图处理，这里发送一个简单的通知或在此执行
        if let context = item.managedObjectContext {
            if let imagePath = item.imagePath {
                ImageManager.shared.deleteImage(relativePath: imagePath)
            }
            context.delete(item)
            try? context.save()
            ThemeManager.shared.showToast("单品已移除", type: .warning)
        }
    }
}

// MARK: - 缩略图视图

struct ClothingThumbnailView: View {
    let item: ClothingItem
    var animation: Namespace.ID? = nil
    
    var body: some View {
        Group {
            if let imagePath = item.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                if let animation = animation {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                }
            } else {
                ZStack {
                    LinearGradient(
                        colors: [AppColors.primary.opacity(0.5), AppColors.secondary.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "tshirt.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                }
            }
        }
        .frame(width: 60, height: 60)
        .cornerRadius(14)
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.3), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

// MARK: - 快速过滤栏组件

struct QuickFilterBar: View {
    @ObservedObject var filter: ClothingFilter
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(ClothingFilter.QuickFilterType.allCases) { type in
                    Button {
                        withAnimation(AppAnimations.quick) {
                            filter.activeQuickFilter = type
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: type.icon)
                                .font(.system(size: 14))
                            Text(type.rawValue)
                                .font(AppFonts.body(13))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(filter.activeQuickFilter == type ? AppColors.primary : Color.primary.opacity(0.05))
                        .foregroundColor(filter.activeQuickFilter == type ? .white : .primary)
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
    }
}
