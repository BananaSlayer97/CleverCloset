//
//  RecommendationView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import CoreLocation
struct RecommendationView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var locationManager = LocationManager.shared
    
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
                if locationManager.authorizationStatus == .denied {
                    Text("请在系统设置中允许访问位置以获取当地天气").font(.caption).foregroundColor(.secondary)
                }
                
                // 调试信息 (仅在开发时显示，或暂时保留帮助排查)
                if let loc = locationManager.location {
                    Text("当前定位: \(loc.coordinate.latitude), \(loc.coordinate.longitude)")
                        .font(.caption2).foregroundColor(.secondary)
                } else {
                    Button("点击获取定位") {
                        locationManager.requestPermission()
                        locationManager.requestLocation()
                    }
                    .font(.caption).buttonStyle(.bordered)
                }
                
                if let weather = weather {
                    WeatherCard(weather: weather)
                }
                
                contentSection
                
                refreshButton
            }
            .padding(24)
        }
        .navigationTitle("穿搭推荐")
        .task { await loadData() }
        .onChange(of: locationManager.location) { _, _ in
            Task { await loadData() }
        }
        .onAppear {
            locationManager.requestPermission()
        }
        .sheet(item: $selectedRecommendation) { recommendation in
            WearRecommendationSheet(recommendation: recommendation, context: viewContext)
        }
    }
    
    @ViewBuilder
    private var contentSection: some View {
        if isLoading {
            VStack(spacing: 16) {
                ForEach(0..<2, id: \.self) { _ in SkeletonView().frame(height: 180) }
            }
        } else if recommendations.isEmpty {
            EmptyStateView(icon: "star", title: "无法生成推荐", description: "请先添加衣物并等待天气数据加载")
        } else {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader("今日推荐", icon: "star")
                ForEach(Array(recommendations.enumerated()), id: \.element.id) { index, recommendation in
                    RecommendationCard(recommendation: recommendation, index: index + 1) {
                        selectedRecommendation = recommendation
                    }
                }
            }
        }
    }
    
    private var refreshButton: some View {
        Button(action: refreshRecommendations) {
            Label("换一批推荐", systemImage: "arrow.clockwise")
                .font(AppFonts.headline()).foregroundColor(.white)
                .padding(.horizontal, 24).padding(.vertical, 12)
                .background(AppColors.gradientSecondary).cornerRadius(12)
        }
        .buttonStyle(.plain).magneticHover().padding(.top, 8)
    }
    
    // MARK: - Logic
    
    private func loadData() async {
        isLoading = true
        
        let lat = locationManager.location?.coordinate.latitude
        let lon = locationManager.location?.coordinate.longitude
        
        do {
            weather = try await WeatherService.shared.getCurrentWeather(latitude: lat, longitude: lon)
        } catch {
            print("RecommendationView: 天气加载失败 - \(error.localizedDescription)")
            // 失败时也生成推荐（使用默认天气或无天气逻辑）
        }
        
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
        Task { await loadData() }
    }
}

#Preview {
    NavigationStack {
        RecommendationView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}
