//
//  CleverClosetApp.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData
import CoreSpotlight

@main
struct CleverClosetApp: App {
    let persistenceController = PersistenceController.shared
    @State private var isShowingLaunch = true
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            if isShowingLaunch {
                LaunchView()
                    #if os(macOS)
                    .frame(minWidth: 1000, minHeight: 700)
                    #endif
                    .transition(.opacity)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                isShowingLaunch = false
                            }
                        }
                    }
            } else if !hasCompletedOnboarding {
                OnboardingView(isCompleted: $hasCompletedOnboarding)
                    .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading)))
            } else {
                ContentView()
                    .environment(\.managedObjectContext, persistenceController.container.viewContext)
                    #if os(macOS)
                    .frame(minWidth: 1000, minHeight: 700)
                    #endif
                    .transition(.opacity)
                    .onContinueUserActivity(CSSearchableItemActionType) { activity in
                        if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String {
                            // 触发内部路由跳转
                            print("Spotlight selection: \(id)")
                            NotificationCenter.default.post(name: NSNotification.Name("OpenClothingItem"), object: id)
                        }
                    }
            }
        }
    }
}
