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
            VStack(spacing: 2) {
                HStack(alignment: .center, spacing: 20) {
                    // 左侧：温度与城市
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .top, spacing: 4) {
                            Text("\(Int(weather.temperature))")
                                .font(.system(size: 64, weight: .thin, design: .rounded))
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
                            .frame(width: 60, height: 60)
                            .symbolEffect(.bounce, value: animate)
                            .shadow(color: .black.opacity(0.2), radius: 10, y: 10)
                        
                        Text(weather.condition.rawValue)
                            .font(AppFonts.title(24))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                
                // 详细数据网格
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 20) {
                    detailItem(icon: "thermometer.medium", value: "\(Int(weather.feelsLike))°", label: L10n.Weather.feelsLike)
                    detailItem(icon: "humidity", value: "\(Int(weather.humidity))%", label: L10n.Weather.humidity)
                    detailItem(icon: "wind", value: "\(Int(weather.windSpeed))m/s", label: L10n.Weather.windSpeed)
                    detailItem(icon: "eye", value: "\(Int(weather.visibility/1000))km", label: L10n.Weather.visibility)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial.opacity(0.3))
                .cornerRadius(12)
                .padding(.horizontal, 16)
                .padding(.top, 2)
            }
            .padding(.bottom, 12)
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
        .padding(12)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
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
            // Background Layer
            Rectangle()
                .fill(.ultraThinMaterial)
                .background(Color(white: 0.1).opacity(0.8)) // Add darker background to hide underlying content
                .ignoresSafeArea()
                .matchedGeometryEffect(id: "background\(recommendation.id)", in: namespace)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header Area
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(L10n.Recommendation.detailsTitle)
                                .font(AppFonts.title(32))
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
                        
                        Text(recommendation.reason)
                            .font(AppFonts.body(16))
                            .foregroundStyle(.secondary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.05))
                            .cornerRadius(12)
                            .matchedGeometryEffect(id: "reason\(recommendation.id)", in: namespace)
                    }
                    .padding(.top, 80) // More space for close button
                    
                    Divider()
                    
                    // Items Grid
                    VStack(alignment: .leading, spacing: 16) {
                        Text(L10n.Recommendation.includedItems)
                            .font(AppFonts.headline(20))
                            .foregroundStyle(.primary)
                        
                        ForEach(recommendation.items, id: \.self) { item in
                            HStack(spacing: 16) {
                                RecommendationItemThumbnail(item: item)
                                    .frame(width: 70, height: 70)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.name ?? L10n.Recommendation.unnamedItem)
                                        .font(AppFonts.headline(16))
                                        .foregroundStyle(.primary)
                                    
                                    HStack {
                                        if let brand = item.brand, !brand.isEmpty {
                                            Text(brand)
                                                .font(.caption)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.primary.opacity(0.05))
                                                .cornerRadius(4)
                                        }
                                        Text(item.categoryEnum?.displayName ?? "")
                                            .font(AppFonts.caption())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary.opacity(0.5))
                            }
                            .padding(12)
                            .background(Color.primary.opacity(0.03))
                            .cornerRadius(16)
                        }
                    }
                    
                    Spacer(minLength: 100)
                }
                .padding(24)
            }
            .scrollIndicators(.hidden)
            
            // Close Button
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.secondary)
                    .padding(24)
                    .background(Circle().fill(.ultraThinMaterial).blur(radius: 10))
            }
            
            // Floating Confirm Button
            VStack {
                Spacer()
                Button(action: onConfirm) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                        Text(L10n.Recommendation.confirmOutfit)
                            .font(AppFonts.headline(18))
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                    .background(
                        LinearGradient(colors: [AppColors.primary, AppColors.primary.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .clipShape(Capsule())
                    .shadow(color: AppColors.primary.opacity(0.4), radius: 10, y: 5)
                    .scaleEffect(1.0)
                }
                .buttonStyle(ScaleButtonStyle())
                .padding(24)
            }
        }
        .zIndex(2)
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
                if let imagePath = item.imagePath, let image = ImageManager.shared.loadThumbnail(relativePath: imagePath, pointSize: CGSize(width: 80, height: 80)) {
                    Image(platformImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: "tshirt")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 60, height: 60)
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
    @FocusState private var isNoteFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(L10n.Recommendation.confirmOutfit)
                    .font(AppFonts.title(22))
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .padding(.bottom, -10)
            
            ScrollView {
                VStack(spacing: 24) {
                    // Items Preview
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(recommendation.items, id: \.self) { item in
                                RecommendationItemThumbnail(item: item)
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    
                    VStack(spacing: 20) {
                        // Date Picker
                        HStack {
                            Image(systemName: "calendar")
                                .foregroundStyle(AppColors.primary)
                                .font(.title3)
                                .frame(width: 24)
                            
                            DatePicker(L10n.Recommendation.date, selection: $date, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                            
                            Spacer()
                        }
                        .padding(16)
                        .background(Color.primary.opacity(0.03))
                        .cornerRadius(16)
                        
                        // Note Input
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "note.text")
                                    .foregroundStyle(AppColors.primary)
                                Text(L10n.Recommendation.addNote)
                                    .font(AppFonts.headline(14))
                            }
                            
                            TextField("记录你的穿搭感受...", text: $note, axis: .vertical)
                                .lineLimit(3...6)
                                .textFieldStyle(.plain)
                                .padding(12)
                                .background(Color.primary.opacity(0.03))
                                .cornerRadius(12)
                                .focused($isNoteFocused)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isNoteFocused ? AppColors.primary.opacity(0.3) : Color.clear, lineWidth: 1)
                                )
                        }
                        .padding(16)
                        .background(Color.primary.opacity(0.02))
                        .cornerRadius(16)
                    }
                    .padding(.horizontal, 24)
                    
                    // Action Button
                    Button(action: saveRecord) {
                        HStack {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                                    .padding(.trailing, 4)
                            }
                            Text(isSaving ? "Creating Record..." : L10n.Recommendation.confirmExecution)
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AppColors.primary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: AppColors.primary.opacity(0.3), radius: 8, y: 4)
                    }
                    .disabled(isSaving)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
        #if os(macOS)
        .frame(width: 420, height: 550)
        #endif
        .background(.ultraThinMaterial)
        .cornerRadius(24)
    }
    
    private func saveRecord() {
        isSaving = true
        
        // Simulate a small delay for better UX
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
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
}
