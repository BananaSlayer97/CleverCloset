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
    @State private var showSemanticSearch = false // AI 语义搜索
    @State private var semanticQuery = ""
    
    // ✨ 视图模式
    enum ViewMode: String, CaseIterable {
        case list = "列表"
        case grid = "网格"
        
        var icon: String {
            switch self {
            case .list: return "list.bullet"
            case .grid: return "square.grid.2x2"
            }
        }
    }
    @State private var viewMode: ViewMode = .list
    
    var body: some View {
        Group {
            FilteredList(filter: filter, selection: $selection, animation: animation, viewMode: $viewMode)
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
                    
                    Button(action: { 
                        HapticManager.shared.medium()
                        showSemanticSearch = true 
                    }) {
                        Image(systemName: "sparkles")
                            .symbolEffect(.bounce, value: showSemanticSearch)
                            .rippleEffect() // Phase 13 Ripple
                    }
                    .foregroundColor(AppColors.primary)
                    .ccTapEffect() // Phase 13 Tap Scale
                    
                    // ✨ 视图模式切换
                    Button(action: {
                        HapticManager.shared.light()
                        withAnimation(AppAnimations.smooth) {
                            viewMode = viewMode == .list ? .grid : .list
                        }
                    }) {
                        Image(systemName: viewMode.icon)
                            .symbolEffect(.bounce, value: viewMode)
                    }
                    .foregroundColor(.secondary)
                    .ccTapEffect()
                    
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
        .sheet(isPresented: $showSemanticSearch) {
            SemanticSearchSheet(query: $semanticQuery) { result in
                filter.applySemanticFilter(result)
            }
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
    @Binding var viewMode: ClothesListView.ViewMode // ✨ 改为 @Binding
    
    @FetchRequest private var clothItems: FetchedResults<ClothingItem>
    
    init(filter: ClothingFilter, selection: Binding<ClothingItem?>, animation: Namespace.ID, viewMode: Binding<ClothesListView.ViewMode>) {
        self.filter = filter
        self._selection = selection
        self.animation = animation
        self._viewMode = viewMode
        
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
                    // ✨ 结果统计提示
                    if filter.isFiltering {
                        HStack {
                            Text("找到 \(clothItems.count) 件符合条件的衣物")
                                .font(AppFonts.caption(11))
                                .foregroundColor(.secondary)
                            Spacer()
                            Button("清除筛选") {
                                withAnimation { filter.reset() }
                            }
                            .buttonStyle(.plain)
                            .font(AppFonts.caption(11))
                            .foregroundColor(AppColors.primary)
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                    }

                    // ✨ 根据视图模式切换显示
                    if viewMode == .list {
                        // 列表视图
                        List(selection: $selection) {
                            // 按大类分组显示
                            ForEach(groupedItems, id: \.category.identifier) { group in
                                Section {
                                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                                        EnhancedClothingRow(item: item, animation: animation, index: index)
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                withAnimation(.spring()) {
                                                    selection = item
                                                }
                                            }
                                            .listRowBackground(selection == item ? AppColors.primary.opacity(0.1) : Color.clear)
                                    }
                                } header: {
                                    HStack {
                                        Text(group.category.rawValue)
                                            .font(AppFonts.headline(16))
                                            .foregroundColor(.primary)
                                        Spacer()
                                        Text("\(group.items.count)件")
                                            .font(AppFonts.caption(12))
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                        .listStyle(.inset)
                    } else {
                        // ✨ 网格视图
                        ScrollView {
                            LazyVGrid(columns: [
                                GridItem(.adaptive(minimum: 180, maximum: 220), spacing: 16)
                            ], spacing: 16) {
                                ForEach(Array(clothItems.enumerated()), id: \.element.id) { index, item in
                                    GridClothingCard(item: item, animation: animation)
                                        .onTapGesture {
                                            withAnimation(.spring()) {
                                                selection = item
                                            }
                                        }
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(selection == item ? AppColors.primary : Color.clear, lineWidth: 2)
                                        )
                                }
                            }
                            .padding(16)
                        }
                    }
                }
            }
        }
        .task {
            if let weather = await OutfitRecommendationService.shared.getCurrentWeather() {
                withAnimation {
                    weatherCondition = weather.condition
                }
            }
        }
    }
    
    // ✨ 按大类分组
    private var groupedItems: [(category: ClothingCategory, items: [ClothingItem])] {
        let grouped = Dictionary(grouping: clothItems) { item -> ClothingCategory in
            return item.categoryEnum ?? .accessory
        }
        
        // 按预定义顺序排序
        let order: [ClothingCategory] = [.top, .bottom, .dress, .outer, .shoes, .accessory]
        return order.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return (category, Array(items))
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
    var index: Int = 0
    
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
                .fill(isHovered ? AppColors.primary.opacity(0.08) : Color.clear)
        )
        .animation(.easeInOut(duration: 0.2), value: isHovered)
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
                        .matchedGeometryEffect(id: "thumb-\(item.objectID)", in: animation)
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
        VStack(spacing: 0) {
            // 第一层：智能筛选 + 大类图标
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    // 1. 全部按钮
                    filterButton(title: "全部", icon: "square.grid.2x2", isSelected: isAllSelected) {
                        withAnimation { filter.reset() }
                    }
                    
                    Divider().frame(height: 20)
                    
                    // 2. 智能筛选组
                    ForEach([ClothingFilter.QuickFilterType.recent, .popular, .highValue, .idle], id: \.self) { type in
                        filterButton(title: type.rawValue, icon: type.icon, isSelected: filter.activeQuickFilter == type) {
                            withAnimation { filter.activeQuickFilter = type }
                        }
                    }
                    
                    Divider().frame(height: 20)
                    
                    // 3. 大类图标组
                    ForEach(ClothingCategory.allCases, id: \.self) { category in
                        categoryButton(category)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            }
            
            // 第二层：展开的子类（当选中且仅选中一个大类时展示）
            if let selectedCategory = currentSingleCategory {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        Text("\(selectedCategory.rawValue)细分:")
                            .font(AppFonts.caption(11))
                            .foregroundColor(.secondary)
                            .padding(.trailing, 4)
                        
                        ForEach(selectedCategory.subCategories, id: \.identifier) { sub in
                            let isSubSelected = filter.selectedSubCategories.contains(sub.rawValue)
                            Button {
                                withAnimation(AppAnimations.quick) {
                                    if isSubSelected {
                                        filter.selectedSubCategories.remove(sub.rawValue)
                                    } else {
                                        filter.selectedSubCategories.insert(sub.rawValue)
                                    }
                                }
                            } label: {
                                Text(sub.rawValue)
                                    .font(AppFonts.caption(12))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(isSubSelected ? AppColors.primary.opacity(0.15) : Color.primary.opacity(0.04))
                                    .foregroundColor(isSubSelected ? AppColors.primary : .secondary)
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isSubSelected ? AppColors.primary : Color.clear, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 14)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(VisualEffectView(material: .titlebar, blendingMode: .withinWindow))
    }
    
    // MARK: - 辅助组件
    
    private var isAllSelected: Bool {
        !filter.isFiltering
    }
    
    private var currentSingleCategory: ClothingCategory? {
        guard filter.selectedCategories.count == 1,
              let catId = filter.selectedCategories.first else { return nil }
        return ClothingCategory.from(identifier: catId)
    }
    
    private func filterButton(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                Text(title)
                    .font(AppFonts.headline(13))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? AppColors.primary : Color.primary.opacity(0.05))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
        .ccHoverEffect()
    }
    
    private func categoryButton(_ category: ClothingCategory) -> some View {
        let isSelected = filter.selectedCategories.contains(category.identifier)
        return Button {
            withAnimation(AppAnimations.liquid) {
                if isSelected {
                    filter.selectedCategories.remove(category.identifier)
                    filter.selectedSubCategories.removeAll()
                } else {
                    filter.selectedCategories = [category.identifier]
                    filter.selectedSubCategories.removeAll()
                }
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: categoryIcon(for: category))
                    .font(.system(size: 18))
                    .frame(width: 20, height: 20) // ✨ 固定宽高确保对齐
                Text(category.rawValue)
                    .font(AppFonts.caption(10))
            }
            .frame(width: 50) // ✨ 略微加宽防止文字溢出
            .foregroundColor(isSelected ? AppColors.primary : .secondary)
            .scaleEffect(isSelected ? 1.1 : 1.0)
        }
        .buttonStyle(.plain)
        .ccHoverEffect()
    }
    
    private func categoryIcon(for category: ClothingCategory) -> String {
        switch category {
        case .top: return "tshirt"
        case .bottom: return "hanger"
        case .dress: return "sparkles" // ✨ 使用兼容性更好的图标
        case .outer: return "cloud.sun.rain"
        case .shoes: return "shoe"
        case .accessory: return "handbag"
        }
    }
}

// MARK: - Grid Clothing Card ✨

struct GridClothingCard: View {
    let item: ClothingItem
    var animation: Namespace.ID
    
    @State private var isHovered = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 图片区域
            ZStack(alignment: .topTrailing) {
                if let imagePath = item.imagePath,
                   let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 180)
                        .clipped()
                } else {
                    ZStack {
                        Rectangle()
                            .fill(Color.gray.opacity(0.1))
                            .frame(height: 180)
                        Image(systemName: "tshirt.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.gray.opacity(0.3))
                    }
                }
                
                // 悬浮标签：穿着次数
                if item.wearCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                        Text("\(item.wearCount)")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial)
                    .background(Color.orange.opacity(0.6))
                    .clipShape(Capsule())
                    .padding(8)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
            // 信息区域
            VStack(alignment: .leading, spacing: 6) {
                // 第一行：类别 & 品牌
                HStack(alignment: .firstTextBaseline) {
                    Text(item.subCategory ?? item.categoryEnum?.rawValue ?? "未分类")
                        .font(AppFonts.headline(15))
                        .lineLimit(1)
                    
                    if let brand = item.brand, !brand.isEmpty {
                        Text(brand)
                            .font(AppFonts.caption(11))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                
                // 第二行：颜色点 & 购买价格
                HStack {
                    // 颜色点堆叠
                    if !item.colors.isEmpty {
                        HStack(spacing: -6) {
                            ForEach(item.colors.prefix(3), id: \.self) { colorId in
                                Circle()
                                    .fill(ColorMapping.color(for: colorId))
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().stroke(.background, lineWidth: 1.5))
                                    .shadow(color: .black.opacity(0.1), radius: 1, x: 0, y: 1)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    if item.price > 0 {
                        Text(item.priceText)
                            .font(AppFonts.mono(12))
                            .foregroundColor(AppColors.primary.opacity(0.8))
                    }
                }
            }
            .padding(12)
        }
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isHovered ? AppColors.primary.opacity(0.3) : Color.primary.opacity(0.08), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(isHovered ? 0.12 : 0.05), radius: isHovered ? 12 : 6, x: 0, y: isHovered ? 6 : 3)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
