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
    @Namespace private var namespace
    @State private var showConfirmSheet = false
    
    var body: some View {
        ZStack(alignment: .top) {
            // Layer 0: Background & Header
            // We use Color.clear to let the global MeshGradient show through
            Color.clear
            
            if let weather = weather {
                WeatherHeaderView(weather: weather)
                    .zIndex(0)
            }
            
            // Layer 1: Scrollable Content
            ScrollView {
                VStack(spacing: 10) {
                    // Spacer for Header
                    Color.clear.frame(height: 300)
                    
                    if locationManager.authorizationStatus == .denied {
                        VStack(spacing: 8) {
                            Image(systemName: "location.slash.fill")
                                .font(.system(size: 30))
                            Text(L10n.Recommendation.locationNotice)
                                .font(AppFonts.body(14))
                                .multilineTextAlignment(.center)
                        }
                        .foregroundStyle(.secondary)
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                    }
                    
                    contentSection
                    
                    refreshButton
                        .padding(.bottom, 100)
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            // Layer 2: Hero Overlay
            if let selected = selectedRecommendation {
                RecommendationHeroView(
                    recommendation: selected,
                    namespace: namespace,
                    onClose: {
                        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                            selectedRecommendation = nil
                        }
                    },
                    onConfirm: {
                        showConfirmSheet = true
                    }
                )
                .zIndex(2)
                .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .background(Color.black.opacity(selectedRecommendation != nil ? 1 : 0)) // Dim background when detail is open
        .ignoresSafeArea(edges: .top)
        .task { await loadData() }
        .onChange(of: locationManager.location) { _, _ in
            Task { await loadData() }
        }
        .onAppear {
            locationManager.requestPermission()
        }
        .sheet(isPresented: $showConfirmSheet) {
            if let selected = selectedRecommendation {
                WearRecommendationSheet(recommendation: selected, context: viewContext)
            }
        }
    }
    
    @ViewBuilder
    private var contentSection: some View {
        if isLoading {
            VStack(spacing: 12) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
                Image(systemName: "sparkles")
                    .font(.system(size: 24))
                    .foregroundColor(AppColors.primary)
                Text(L10n.Recommendation.analyzing)
                    .font(AppFonts.headline(16))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .frame(height: 200)
        } else if recommendations.isEmpty {
            ContentUnavailableView(
                L10n.Recommendation.emptyTitle,
                systemImage: "wand.and.stars",
                description: Text(L10n.Recommendation.emptyDescription)
            )
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.Recommendation.today)
                        .font(AppFonts.title(28))
                    Spacer()
                    
                    Button(action: refreshRecommendations) {
                        Label(L10n.Recommendation.refresh, systemImage: "arrow.clockwise")
                            .font(AppFonts.headline(14))
                    }
                }
                .foregroundStyle(.primary)
                .padding(.leading, 8)
                .padding(.bottom, -8)
                
                ForEach(Array(recommendations.enumerated()), id: \.element.id) { index, recommendation in
                    if selectedRecommendation?.id != recommendation.id {
                        RecommendationCard(
                            recommendation: recommendation,
                            index: index + 1,
                            namespace: namespace
                        ) {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                                selectedRecommendation = recommendation
                            }
                        }
                    } else {
                        // Placeholder to keep layout stability
                        Color.clear.frame(height: 180)
                    }
                }
            }
        }
    }
    
    private var refreshButton: some View {
        Button(action: refreshRecommendations) {
            HStack {
                Image(systemName: "arrow.triangle.2.circlepath")
                Text("换一批灵感")
            }
            .font(AppFonts.headline())
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.2))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(.white.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
    
    // MARK: - Logic
    
    private func loadData() async {
        isLoading = true
        
        let lat = locationManager.location?.coordinate.latitude
        let lon = locationManager.location?.coordinate.longitude
        
        do {
            // 模拟延迟以展示动画
            try await Task.sleep(nanoseconds: 500_000_000)
            weather = try await WeatherService.shared.getCurrentWeather(latitude: lat, longitude: lon)
        } catch {
            print("RecommendationView: 天气加载失败 - \(error.localizedDescription)")
        }
        
        if let weather = weather {
            recommendations = await OutfitRecommendationService.shared.generateRecommendations(
                weather: weather,
                items: Array(allItems),
                recentRecords: Array(recentRecords)
            )
        }
        
        isLoading = false
        HapticManager.shared.success()
    }
    
    private func refreshRecommendations() {
        HapticManager.shared.medium()
        Task { await loadData() }
    }
}

#Preview {
    NavigationStack {
        RecommendationView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}
