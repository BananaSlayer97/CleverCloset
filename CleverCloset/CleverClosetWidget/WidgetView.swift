//
//  WidgetView.swift
//  CleverClosetWidgetExtension
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import WidgetKit

struct CleverClosetWidgetEntryView : View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            if let recommendation = entry.recommendation {
                switch family {
                case .systemSmall:
                    SmallWidgetView(recommendation: recommendation)
                case .systemMedium:
                    MediumWidgetView(recommendation: recommendation)
                default:
                    SmallWidgetView(recommendation: recommendation)
                }
            } else {
                EmptyWidgetView()
            }
        }
        .containerBackground(for: .widget) {
            AppColors.surfaceBackground
        }
    }
}

// MARK: - Small Widget
struct SmallWidgetView: View {
    let recommendation: OutfitRecommendation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let firstItem = recommendation.items.first,
               let imagePath = firstItem.imagePath,
               let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                Image(platformImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.secondary.opacity(0.1))
                    .frame(height: 80)
                    .overlay(Image(systemName: "tshirt").font(.largeTitle))
            }
            
            Text("今日穿搭")
                .font(AppFonts.caption())
                .foregroundStyle(.secondary)
            
            Text(recommendation.reason)
                .font(AppFonts.caption(12).bold())
                .lineLimit(2)
        }
    }
}

// MARK: - Medium Widget
struct MediumWidgetView: View {
    let recommendation: OutfitRecommendation
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("今日推荐")
                    .font(AppFonts.headline())
                    .foregroundStyle(.primary)
                Text(recommendation.reason)
                    .font(AppFonts.caption())
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: -10) {
                ForEach(Array(recommendation.items.prefix(3)), id: \.id) { item in
                    if let imagePath = item.imagePath,
                       let image = ImageManager.shared.loadImage(relativePath: imagePath) {
                        Image(platformImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 60, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white, lineWidth: 2))
                            .shadow(radius: 2)
                    }
                }
            }
        }
    }
}

// MARK: - Empty State
struct EmptyWidgetView: View {
    var body: some View {
        VStack {
            Image(systemName: "sparkles")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text("暂无推荐")
                .font(AppFonts.caption())
                .foregroundStyle(.secondary)
            Text("打开 App 获取灵感")
                .font(AppFonts.caption(10))
                .foregroundStyle(.secondary.opacity(0.8))
        }
    }
}
