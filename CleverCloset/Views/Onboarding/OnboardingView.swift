//
//  OnboardingView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import UserNotifications
import CoreLocation

struct OnboardingView: View {
    @Binding var isCompleted: Bool
    @State private var currentPage = 0
    
    var body: some View {
        ZStack {
            // 背景层
            MeshGradientView(primaryColor: pageColor(for: currentPage))
                .opacity(0.3)
                .ignoresSafeArea()
            
            VStack {
                Spacer()
                
                TabView(selection: $currentPage) {
                    onboardingPage(
                        image: "sparkles",
                        title: "智能穿搭推荐",
                        description: "结合当地天气与您的衣橱库存，每日为您生成最佳搭配建议。"
                    ).tag(0)
                    
                    onboardingPage(
                        image: "calendar",
                        title: "穿搭日历",
                        description: "记录每一天的OOTD，回顾您的时尚进化史。"
                    ).tag(1)
                    
                    onboardingPage(
                        image: "lock.shield",
                        title: "隐私优先",
                        description: "所有数据均存储在本地。我们需要通知与定位权限以提供核心服务。"
                    ).tag(2)
                }
                #if os(iOS)
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                #endif
                
                Spacer()
                
                // 底部操作区
                VStack(spacing: 20) {
                    if currentPage == 2 {
                        Button(action: requestPermissionsAndComplete) {
                            Text("开启时尚之旅")
                                .font(AppFonts.headline())
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AppColors.primary)
                                .cornerRadius(16)
                        }
                        .padding(.horizontal, 40)
                        
                        Button("暂不授权") {
                            withAnimation { isCompleted = true }
                        }
                        .font(AppFonts.caption())
                        .foregroundColor(.secondary)
                    } else {
                        Button(action: { withAnimation { currentPage += 1 } }) {
                            Text("下一步")
                                .font(AppFonts.headline())
                                .foregroundColor(AppColors.primary)
                        }
                    }
                }
                .padding(.bottom, 60)
            }
        }
        .transition(.opacity)
    }
    
    @ViewBuilder
    private func onboardingPage(image: String, title: String, description: String) -> some View {
        VStack(spacing: 24) {
            Image(systemName: image)
                .font(.system(size: 80))
                .foregroundStyle(AppColors.primary.gradient)
                .symbolEffect(.bounce, value: currentPage)
            
            VStack(spacing: 12) {
                Text(title)
                    .font(AppFonts.title(28))
                    .bold()
                
                Text(description)
                    .font(AppFonts.body())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
            }
        }
        .padding()
    }
    
    private func pageColor(for page: Int) -> Color {
        switch page {
        case 0: return .blue
        case 1: return .orange
        case 2: return .purple
        default: return .gray
        }
    }
    
    private func requestPermissionsAndComplete() {
        // 请求通知权限
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
        
        // 请求位置权限
        let locationManager = CLLocationManager()
        locationManager.requestWhenInUseAuthorization()
        
        // 完成引导
        withAnimation {
            HapticManager.shared.success()
            isCompleted = true
        }
    }
}

#Preview {
    OnboardingView(isCompleted: .constant(false))
}
