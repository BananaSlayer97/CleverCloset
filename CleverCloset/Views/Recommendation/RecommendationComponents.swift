//
//  RecommendationComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import CoreData
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - 天气卡片组件
// MARK: - 沉浸式天气页头
struct WeatherHeaderView: View {
    let weather: WeatherInfo
    @State private var animate = false
    
    var body: some View {
        ZStack {
            // 动态背景
            MeshGradientView(primaryColor: weatherColor)
                .ignoresSafeArea()
            
            // 天气内容
            VStack(spacing: 8) {
                HStack(alignment: .center, spacing: 20) {
                    // 左侧：温度与城市
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .top, spacing: 4) {
                            Text("\(Int(weather.temperature))")
                                .font(.system(size: 88, weight: .thin, design: .rounded))
                                .tracking(-2)
                            Text("°")
                                .font(.system(size: 44, weight: .light, design: .rounded))
                                .padding(.top, 12)
                        }
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.1), radius: 10)
                        
                        HStack {
                            Image(systemName: "location.fill")
                                .font(.caption)
                            Text(weather.cityName)
                                .font(AppFonts.headline())
                        }
                        .foregroundStyle(.white.opacity(0.9))
                    }
                    
                    Spacer()
                    
                    // 右侧：天气图标与状况
                    VStack(alignment: .trailing, spacing: 8) {
                        Image(systemName: weather.condition.icon)
                            .symbolRenderingMode(.multicolor)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 80, height: 80)
                            .symbolEffect(.bounce, value: animate)
                            .shadow(color: .black.opacity(0.2), radius: 10, y: 10)
                        
                        Text(weather.condition.rawValue)
                            .font(AppFonts.title(24))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.top, 60)
                
                // 详细数据网格
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 20) {
                    detailItem(icon: "thermometer.medium", value: "\(Int(weather.feelsLike))°", label: L10n.Weather.feelsLike)
                    detailItem(icon: "humidity", value: "\(Int(weather.humidity))%", label: L10n.Weather.humidity)
                    detailItem(icon: "wind", value: "\(Int(weather.windSpeed))m/s", label: L10n.Weather.windSpeed)
                    detailItem(icon: "eye", value: "\(Int(weather.visibility/1000))km", label: L10n.Weather.visibility)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .background(.ultraThinMaterial.opacity(0.3))
                .cornerRadius(20)
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            .padding(.bottom, 40)
        }
        .onAppear {
            withAnimation(.spring(duration: 1.0)) {
                animate = true
            }
        }
    }
    
    private func detailItem(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .symbolRenderingMode(.hierarchical)
            Text(value)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
            Text(label)
                .font(.system(size: 12))
                .opacity(0.8)
        }
        .foregroundStyle(.white)
    }
    
    private var weatherColor: Color {
        switch weather.condition {
        case .sunny: return Color(hex: "FF9500") // 暖橙
        case .cloudy: return Color(hex: "8E8E93") // 灰色
        case .rainy: return Color(hex: "5E5CE6") // 深蓝
        case .snowy: return Color(hex: "A4BCC4") // 冰蓝
        case .windy: return Color(hex: "30B0C7") // 青色
        }
    }
}

// MARK: - 穿搭推荐卡片 (Liquid Glass Style)
struct RecommendationCard: View {
    let recommendation: OutfitRecommendation
    let index: Int
    let namespace: Namespace.ID
    let onSelect: () -> Void
    
    @State private var isPressed = false
    @State private var appeared = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Text(L10n.Recommendation.cardIndex(index))
                    .font(AppFonts.headline())
                    .foregroundStyle(.primary)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<min(Int(recommendation.score / 20), 5), id: \.self) { _ in
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
            }
            .matchedGeometryEffect(id: "header\(recommendation.id)", in: namespace)
            
            // Items Stack
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(recommendation.items, id: \.self) { item in
                        RecommendationItemThumbnail(item: item)
                    }
                }
                .padding(.horizontal, 4)
            }
            .matchedGeometryEffect(id: "content\(recommendation.id)", in: namespace)
            
            // Reason
            Text(recommendation.reason)
                .font(AppFonts.caption())
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .padding(.vertical, 4)
                .matchedGeometryEffect(id: "reason\(recommendation.id)", in: namespace)
            
            // Action Button
            Button(action: {
                HapticManager.shared.light()
                onSelect()
            }) {
                HStack {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                    Text(L10n.Recommendation.viewDetails)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppColors.primary.opacity(0.1))
                .foregroundStyle(AppColors.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .matchedGeometryEffect(id: "background\(recommendation.id)", in: namespace)
        .appShadow(.float)
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .opacity(appeared ? 1.0 : 0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(AppAnimations.spring.delay(Double(index) * 0.1)) {
                appeared = true
            }
        }
        .onTapGesture {
            onSelect()
        }
    }
}

// MARK: - 推荐详情 Hero 视图
struct RecommendationHeroView: View {
    let recommendation: OutfitRecommendation
    let namespace: Namespace.ID
    let onClose: () -> Void
    let onConfirm: () -> Void
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Header Area (Matched)
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text(L10n.Recommendation.detailsTitle)
                                .font(AppFonts.title(28))
                                .foregroundStyle(.primary)
                            Spacer()
                            HStack(spacing: 4) {
                                ForEach(0..<min(Int(recommendation.score / 20), 5), id: \.self) { _ in
                                    Image(systemName: "star.fill")
                                        .font(.caption)
                                        .foregroundStyle(.yellow)
                                }
                            }
                        }
                        .matchedGeometryEffect(id: "header\(recommendation.id)", in: namespace)
                        
                        Divider()
                        
                        // Items Grid (Details)
                        Text(L10n.Recommendation.includedItems)
                            .font(AppFonts.headline())
                            .foregroundStyle(.secondary)
                        
                        ForEach(recommendation.items, id: \.self) { item in
                            HStack(spacing: 12) {
                                RecommendationItemThumbnail(item: item)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.name ?? L10n.Recommendation.unnamedItem)
                                        .font(AppFonts.headline())
                                    Text(item.categoryEnum?.displayName ?? "")
                                        .font(AppFonts.caption())
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(Color.secondary.opacity(0.05))
                            .cornerRadius(12)
                        }
                        .matchedGeometryEffect(id: "content\(recommendation.id)", in: namespace)
                        
                        Divider()
                        
                        // Reason Area (Matched)
                        Text(L10n.Recommendation.reasonTitle)
                            .font(AppFonts.headline())
                            .foregroundStyle(.secondary)
                        
                        Text(recommendation.reason)
                            .font(AppFonts.body())
                            .foregroundStyle(.primary)
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(12)
                            .matchedGeometryEffect(id: "reason\(recommendation.id)", in: namespace)
                    }
                    .padding(24)
                    .padding(.top, 60) // Safe area
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.5))
            .matchedGeometryEffect(id: "background\(recommendation.id)", in: namespace)
            .ignoresSafeArea()
            
            // Close Button
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.secondary)
                    .padding(24)
            }
            .padding(.top, 40)
            
            // Confirm Button (Floating - Non matched)
            VStack {
                Spacer()
                Button(action: onConfirm) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text(L10n.Recommendation.confirmOutfit)
                            .fontWeight(.bold)
                    }
                    .font(AppFonts.headline())
                    .foregroundStyle(.white)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                    .background(AppColors.primary)
                    .clipShape(Capsule())
                    .shadow(color: AppColors.primary.opacity(0.4), radius: 10, y: 5)
                }
                .padding(24)
            }
        }
    }
}

// MARK: - 按钮动画样式
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.interactiveSpring, value: configuration.isPressed)
    }
}

// MARK: - 推荐单项缩略图
struct RecommendationItemThumbnail: View {
    let item: ClothingItem
    var body: some View {
        VStack(spacing: 8) {
            Group {
                if let imagePath = item.imagePath, let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(platformImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: "tshirt")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 70, height: 70)
            .background(Color.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.white.opacity(0.2), lineWidth: 1)
            )
            
            Text(item.categoryEnum?.displayName ?? "")
                .font(AppFonts.caption(10))
                .foregroundStyle(.secondary)
        }
    }
}


// MARK: - 穿搭确认弹窗
struct WearRecommendationSheet: View {
    let recommendation: OutfitRecommendation
    let context: NSManagedObjectContext
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""
    @State private var date = Date()
    @State private var isSaving = false
    
    var body: some View {
        VStack(spacing: 24) {
            Text(L10n.Recommendation.confirmOutfit).font(AppFonts.title(20))
            HStack(spacing: 16) {
                ForEach(recommendation.items, id: \.self) { item in
                    RecommendationItemThumbnail(item: item)
                }
            }
            Divider()
            DatePicker(L10n.Recommendation.date, selection: $date, displayedComponents: .date)
            TextField(L10n.Recommendation.addNote, text: $note).textFieldStyle(.roundedBorder)
            HStack(spacing: 16) {
                Button(L10n.General.cancel) { dismiss() }.buttonStyle(.bordered)
                Button(action: saveRecord) {
                    if isSaving { ProgressView().scaleEffect(0.8) }
                    else { Text(L10n.Recommendation.confirmExecution) }
                }
                .buttonStyle(.borderedProminent).tint(AppColors.primary).disabled(isSaving)
            }
        }
        .padding(24).frame(width: 400)
    }
    
    private func saveRecord() {
        isSaving = true
        do {
            try OutfitService.shared.createRecord(date: date, note: note.isEmpty ? nil : note, items: recommendation.items, in: context)
            ThemeManager.shared.showToast(L10n.Recommendation.savedToast, type: .success)
            dismiss()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: L10n.Recommendation.errorContext)
            isSaving = false
        }
    }
}
