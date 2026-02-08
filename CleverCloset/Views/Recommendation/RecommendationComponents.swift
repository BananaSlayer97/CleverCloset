//
//  RecommendationComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
import CoreData

// MARK: - 天气卡片组件
// MARK: - 天气卡片组件
struct WeatherCard: View {
    let weather: WeatherInfo
    @State private var appeared = false
    
    var body: some View {
        VStack(spacing: 16) {
            // 上半部分：主要天气
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "location.fill").font(.caption)
                        Text(weather.cityName).font(AppFonts.caption())
                    }.foregroundColor(.white.opacity(0.8))
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(Int(weather.temperature))").font(AppFonts.title(48))
                        Text("°C").font(AppFonts.title(24))
                    }.foregroundColor(.white)
                    Text(weather.condition.rawValue).font(AppFonts.body()).foregroundColor(.white.opacity(0.9))
                }
                Spacer()
                Image(systemName: weather.condition.icon).font(.system(size: 64)).foregroundColor(.white.opacity(0.9)).symbolEffect(.pulse)
            }
            
            Divider().background(Color.white.opacity(0.3))
            
            // 下半部分：详细数据
            HStack(spacing: 0) {
                detailItem(icon: "thermometer", value: "\(Int(weather.feelsLike))°", label: "体感")
                divider
                detailItem(icon: "humidity", value: "\(Int(weather.humidity))%", label: "湿度")
                divider
                detailItem(icon: "wind", value: "\(String(format: "%.1f", weather.windSpeed))m/s", label: "风速")
                divider
                detailItem(icon: "eye", value: "\(weather.visibility/1000)km", label: "能见度")
                divider
                detailItem(icon: "gauge", value: "\(weather.pressure)hPa", label: "气压")
            }
        }
        .padding(24).background(LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
        .cornerRadius(24).shadow(color: gradientColors[0].opacity(0.4), radius: 20, x: 0, y: 10)
        .scaleEffect(appeared ? 1.0 : 0.95).opacity(appeared ? 1.0 : 0)
        .onAppear { withAnimation(AppAnimations.bouncy) { appeared = true } }
    }
    
    private func detailItem(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 14))
            Text(value).font(.system(size: 14, weight: .semibold))
            Text(label).font(.system(size: 10))
        }
        .foregroundColor(.white.opacity(0.9))
        .frame(maxWidth: .infinity)
    }
    
    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.3)).frame(width: 1, height: 30)
    }
    
    private var gradientColors: [Color] {
        switch weather.condition {
        case .sunny: return [Color(hex: "FF512F"), Color(hex: "F09819")]
        case .cloudy: return [Color(hex: "757F9A"), Color(hex: "D7DDE8")]
        case .rainy: return [Color(hex: "304352"), Color(hex: "d7d2cc")]
        case .snowy: return [Color(hex: "E6DADA"), Color(hex: "274046")]
        case .windy: return [Color(hex: "00C9FF"), Color(hex: "92FE9D")]
        }
    }
}

// MARK: - 穿搭推荐卡片
struct RecommendationCard: View {
    let recommendation: OutfitRecommendation
    let index: Int
    let onSelect: () -> Void
    
    @State private var isHovered = false
    @State private var appeared = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("推荐 #\(index)").font(AppFonts.headline())
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<min(Int(recommendation.score / 20), 5), id: \.self) { _ in
                        Image(systemName: "star.fill").font(.caption)
                    }
                }.foregroundColor(.yellow)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(recommendation.items, id: \.self) { item in
                        RecommendationItemThumbnail(item: item)
                    }
                }
            }
            
            Text(recommendation.reason).font(AppFonts.caption()).foregroundColor(.secondary).lineLimit(2)
            
            Button(action: onSelect) {
                HStack {
                    Image(systemName: "checkmark.circle")
                    Text("穿这套")
                }
                .font(AppFonts.headline()).foregroundColor(.white).padding(.horizontal, 20).padding(.vertical, 10)
                .background(AppColors.gradientPrimary).cornerRadius(10)
            }
            .buttonStyle(.plain)
        }
        .padding(20).liquidGlassBackground(radius: 20, opacity: isHovered ? 1.0 : 0.85).floatingEffect()
        .scaleEffect(isHovered ? 1.01 : 1.0).opacity(appeared ? 1.0 : 0).offset(y: appeared ? 0 : 20)
        .onHover { isHovered = $0 }
        .onAppear { withAnimation(AppAnimations.smooth.delay(Double(index) * 0.1)) { appeared = true } }
    }
}

// MARK: - 推荐单项缩略图
struct RecommendationItemThumbnail: View {
    let item: ClothingItem
    var body: some View {
        VStack(spacing: 6) {
            Group {
                if let imagePath = item.imagePath, let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                    Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: "tshirt").font(.title).foregroundStyle(AppColors.gradientPrimary)
                }
            }
            .frame(width: 80, height: 80).background(Color.secondary.opacity(0.1)).cornerRadius(12).clipped()
            Text(item.categoryEnum?.rawValue ?? "").font(AppFonts.caption()).foregroundColor(.secondary)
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
            Text("确认今日穿搭").font(AppFonts.title(20))
            HStack(spacing: 16) {
                ForEach(recommendation.items, id: \.self) { item in
                    RecommendationItemThumbnail(item: item)
                }
            }
            Divider()
            DatePicker("日期", selection: $date, displayedComponents: .date)
            TextField("添加备注...", text: $note).textFieldStyle(.roundedBorder)
            HStack(spacing: 16) {
                Button("取消") { dismiss() }.buttonStyle(.bordered)
                Button(action: saveRecord) {
                    if isSaving { ProgressView().scaleEffect(0.8) }
                    else { Text("确认执行") }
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
            ThemeManager.shared.showToast("今日穿搭已记录！✨", type: .success)
            dismiss()
        } catch {
            ErrorHandler.shared.handleSaveError(error, context: "记录穿搭")
            isSaving = false
        }
    }
}
