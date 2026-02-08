//
//  RecommendationView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

struct RecommendationView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClothingItem.createdAt, ascending: false)],
        animation: .default)
    private var allItems: FetchedResults<ClothingItem>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)],
        predicate: NSPredicate(format: "date >= %@", Calendar.current.date(byAdding: .day, value: -7, to: Date())! as NSDate),
        animation: .default)
    private var recentRecords: FetchedResults<OutfitRecord>
    
    @State private var weather: WeatherInfo?
    @State private var recommendations: [OutfitRecommendation] = []
    @State private var isLoading = true
    @State private var selectedRecommendation: OutfitRecommendation?
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 天气卡片
                if let weather = weather {
                    WeatherCard(weather: weather)
                }
                
                // 推荐列表
                if isLoading {
                    VStack(spacing: 16) {
                        ForEach(0..<3, id: \.self) { _ in
                            SkeletonView()
                                .frame(height: 200)
                        }
                    }
                } else if recommendations.isEmpty {
                    EmptyStateView(
                        icon: "sparkles",
                        title: "无法生成推荐",
                        description: "请先添加一些衣服到衣橱"
                    )
                } else {
                    VStack(alignment: .leading, spacing: 16) {
                        SectionHeader("今日推荐", icon: "sparkles")
                        
                        ForEach(Array(recommendations.enumerated()), id: \.element.id) { index, recommendation in
                            RecommendationCard(
                                recommendation: recommendation,
                                index: index + 1,
                                onSelect: { selectedRecommendation = recommendation }
                            )
                        }
                    }
                }
                
                // 刷新按钮
                Button(action: refreshRecommendations) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("换一批推荐")
                    }
                    .font(AppFonts.headline())
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(AppColors.gradientSecondary)
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
                .hoverEffect()
                .padding(.top, 8)
            }
            .padding(24)
        }
        .navigationTitle("穿搭推荐")
        .task {
            await loadData()
        }
        .sheet(item: $selectedRecommendation) { recommendation in
            WearRecommendationSheet(
                recommendation: recommendation,
                context: viewContext
            )
        }
    }
    
    private func loadData() async {
        isLoading = true
        weather = await OutfitRecommendationService.shared.getCurrentWeather()
        
        if let weather = weather {
            recommendations = OutfitRecommendationService.shared.generateRecommendations(
                weather: weather,
                items: Array(allItems),
                recentRecords: Array(recentRecords)
            )
        }
        isLoading = false
    }
    
    private func refreshRecommendations() {
        Task {
            await loadData()
        }
    }
}

// MARK: - 天气卡片

struct WeatherCard: View {
    let weather: WeatherInfo
    
    @State private var appeared = false
    
    var body: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("今日天气")
                    .font(AppFonts.caption())
                    .foregroundColor(.white.opacity(0.8))
                
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(Int(weather.temperature))")
                        .font(AppFonts.title(48))
                    Text("°C")
                        .font(AppFonts.title(24))
                }
                .foregroundColor(.white)
                
                Text(weather.condition.rawValue)
                    .font(AppFonts.body())
                    .foregroundColor(.white.opacity(0.9))
            }
            
            Spacer()
            
            Image(systemName: weather.condition.icon)
                .font(.system(size: 64))
                .foregroundColor(.white.opacity(0.9))
                .symbolEffect(.pulse)
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(24)
        .shadow(color: gradientColors[0].opacity(0.4), radius: 20, x: 0, y: 10)
        .scaleEffect(appeared ? 1.0 : 0.95)
        .opacity(appeared ? 1.0 : 0)
        .onAppear {
            withAnimation(AppAnimations.bouncy) {
                appeared = true
            }
        }
    }
    
    private var gradientColors: [Color] {
        switch weather.condition {
        case .sunny:
            return [Color(hex: "FF512F"), Color(hex: "F09819")]
        case .cloudy:
            return [Color(hex: "757F9A"), Color(hex: "D7DDE8")]
        case .rainy:
            return [Color(hex: "304352"), Color(hex: "d7d2cc")]
        case .snowy:
            return [Color(hex: "E6DADA"), Color(hex: "274046")]
        case .windy:
            return [Color(hex: "00C9FF"), Color(hex: "92FE9D")]
        }
    }
}

// MARK: - 推荐卡片

struct RecommendationCard: View {
    let recommendation: OutfitRecommendation
    let index: Int
    let onSelect: () -> Void
    
    @State private var isHovered = false
    @State private var appeared = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 标题行
            HStack {
                Text("推荐 #\(index)")
                    .font(AppFonts.headline())
                
                Spacer()
                
                HStack(spacing: 4) {
                    ForEach(0..<min(Int(recommendation.score / 20), 5), id: \.self) { _ in
                        Image(systemName: "star.fill")
                            .font(.caption)
                    }
                }
                .foregroundColor(.yellow)
            }
            
            // 衣物预览
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(recommendation.items, id: \.self) { item in
                        RecommendationItemThumbnail(item: item)
                    }
                }
            }
            
            // 推荐理由
            Text(recommendation.reason)
                .font(AppFonts.caption())
                .foregroundColor(.secondary)
                .lineLimit(2)
            
            // 穿这套按钮
            Button(action: onSelect) {
                HStack {
                    Image(systemName: "checkmark.circle")
                    Text("穿这套")
                }
                .font(AppFonts.headline())
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(AppColors.gradientPrimary)
                .cornerRadius(10)
            }
            .buttonStyle(.plain)
            .hoverEffect()
        }
        .padding(20)
        .background(isHovered ? Color.primary.opacity(0.03) : .clear)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(isHovered ? 0.1 : 0.05), radius: isHovered ? 15 : 8, x: 0, y: isHovered ? 8 : 4)
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .opacity(appeared ? 1.0 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(AppAnimations.spring, value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear {
            withAnimation(AppAnimations.smooth.delay(Double(index) * 0.1)) {
                appeared = true
            }
        }
    }
}

// MARK: - 推荐项缩略图

struct RecommendationItemThumbnail: View {
    let item: ClothingItem
    
    var body: some View {
        VStack(spacing: 6) {
            Group {
                if let imagePath = item.imagePath,
                   let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: "tshirt")
                        .font(.title)
                        .foregroundStyle(AppColors.gradientPrimary)
                }
            }
            .frame(width: 80, height: 80)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(12)
            .clipped()
            
            Text(item.categoryEnum?.rawValue ?? "")
                .font(AppFonts.caption())
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - 穿这套弹窗

struct WearRecommendationSheet: View {
    let recommendation: OutfitRecommendation
    let context: NSManagedObjectContext
    
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""
    @State private var date = Date()
    @State private var isSaving = false
    
    var body: some View {
        VStack(spacing: 24) {
            Text("确认今日穿搭")
                .font(AppFonts.title(20))
            
            // 预览
            HStack(spacing: 16) {
                ForEach(recommendation.items, id: \.self) { item in
                    RecommendationItemThumbnail(item: item)
                }
            }
            
            Divider()
            
            // 日期
            DatePicker("日期", selection: $date, displayedComponents: .date)
            
            // 备注
            TextField("添加备注...", text: $note)
                .textFieldStyle(.roundedBorder)
            
            // 按钮
            HStack(spacing: 16) {
                Button("取消") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Button(action: saveRecord) {
                    if isSaving {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Text("确认")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primary)
                .disabled(isSaving)
            }
        }
        .padding(24)
        .frame(width: 400)
    }
    
    private func saveRecord() {
        isSaving = true
        
        let record = OutfitRecord.create(in: context)
        record.date = date
        record.note = note.isEmpty ? nil : note
        
        // 添加衣物关系
        recommendation.items.forEach { record.addClothingItem($0) }
        
        // 更新穿着统计
        for item in recommendation.items {
            item.wearCount += 1
            item.lastWornAt = date
        }
        
        do {
            try context.save()
            ThemeManager.shared.showToast("今日穿搭已记录，愿你有美好的一天！✨", type: .success)
            dismiss()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: "记录穿搭")
            isSaving = false
        }
    }
}

#Preview {
    RecommendationView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
