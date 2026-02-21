//
//  CleverClosetApp.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import SwiftData
import CoreSpotlight

@main
struct CleverClosetApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @StateObject private var languageManager = LanguageManager.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([ClothingItem.self, OutfitRecord.self])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            print("⚠️ ModelContainer creation failed: \(error)")
            print("⚠️ Attempting to delete old database and retry...")

            // 删除可能损坏的 SwiftData 默认存储
            if let appSupportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
                let storeFiles = [
                    "default.store",
                    "default.store-shm",
                    "default.store-wal",
                    // 旧的 App Group 迁移留下的文件
                    "CleverCloset.sqlite",
                    "CleverCloset.sqlite-shm",
                    "CleverCloset.sqlite-wal"
                ]
                for file in storeFiles {
                    let url = appSupportDir.appendingPathComponent(file)
                    try? FileManager.default.removeItem(at: url)
                }
            }

            // 也尝试清理 App Group 容器中的旧数据
            if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.clevercloset") {
                let oldFiles = [
                    "CleverCloset.sqlite",
                    "CleverCloset.sqlite-shm",
                    "CleverCloset.sqlite-wal"
                ]
                for file in oldFiles {
                    try? FileManager.default.removeItem(at: groupURL.appendingPathComponent(file))
                }
            }

            do {
                return try ModelContainer(for: schema, configurations: [modelConfiguration])
            } catch {
                fatalError("Could not create ModelContainer after cleanup: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            Group {
                if !hasCompletedOnboarding {
                    OnboardingView(isCompleted: $hasCompletedOnboarding)
                        .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading)))
                } else {
                    ContentView()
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
        .modelContainer(sharedModelContainer)
    }
}
