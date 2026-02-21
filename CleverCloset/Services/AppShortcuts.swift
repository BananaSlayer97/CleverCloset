//
//  AppShortcuts.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import AppIntents
import SwiftUI

// 1. 定义 Intent
struct SuggestOutfitIntent: AppIntent {
    static var title: LocalizedStringResource = "今日穿搭推荐"
    static var description = IntentDescription("根据当前天气和您的衣橱生成最佳搭配建议。")
    static var openAppWhenRun: Bool = true // 需要打开 App 展示 UI
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        // 获取数据
        // 注意：这里需要访问 Service 层
        // 由于 Intent 运行在 Extension 中，访问 CoreData 需要 Shared Container 或者直接在主 App 运行 (openAppWhenRun = true)
        
        // 简化的逻辑：触发一次刷新并返回文本
        // 实际上这应该返回一个自定义的 Entity，但为了 MVP 我们先返回文本
        
        // 模拟：让 App 导航到推荐页
        NotificationCenter.default.post(name: NSNotification.Name("OpenRecommendation"), object: nil)
        
        return .result(value: "正在为您生成今日推荐，请查看屏幕。")
    }
}

// 2. 定义 Shortcuts Provider
struct CleverClosetShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SuggestOutfitIntent(),
            phrases: [
                "在 \(.applicationName) 中推荐穿搭",
                "Ask \(.applicationName) what to wear",
                "在 \(.applicationName) 中看看今天穿什么"
            ],
            shortTitle: "今日推荐",
            systemImageName: "tshirt"
        )
        
        AppShortcut(
            intent: AddClothingIntent(),
            phrases: [
                "用 \(.applicationName) 录入新衣服",
                "在 \(.applicationName) 中添加单品",
                "拍照添加到 \(.applicationName)"
            ],
            shortTitle: "添加衣物",
            systemImageName: "tshirt.badge.plus"
        )
    }
}
