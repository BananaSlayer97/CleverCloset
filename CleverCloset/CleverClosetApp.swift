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
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @StateObject private var languageManager = LanguageManager.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if !hasCompletedOnboarding {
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
            .environment(\.locale, languageManager.locale)
            .id(languageManager.selectedLanguage) // Force view refresh on language change
        }
    }
}
