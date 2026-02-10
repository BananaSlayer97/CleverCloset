//
//  Provider.swift
//  CleverClosetWidgetExtension
//
//  Created by ya liu on 2026/2/10.
//

import WidgetKit
import SwiftUI
import CoreData

struct OutfitEntry: TimelineEntry {
    let date: Date
    let recommendation: OutfitRecommendation?
}

struct Provider: TimelineProvider {
    // 使用与主 App 相同的 PersistenceController (需确保 Persistence.swift 已加入 Target)
    let persistenceController = PersistenceController.shared
    
    func placeholder(in context: Context) -> OutfitEntry {
        OutfitEntry(date: Date(), recommendation: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (OutfitEntry) -> ()) {
        let entry = OutfitEntry(date: Date(), recommendation: nil)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OutfitEntry>) -> ()) {
        var entries: [OutfitEntry] = []
        
        // 生成当前时间的 Entry
        let currentDate = Date()
        
        // 从 Core Data 获取最近的推荐或记录
        // 注意：由于 Widget 运行在独立进程，必须通过 App Group 共享的 Core Data 获取
        let recommendation = fetchLatestRecommendation()
        
        let entry = OutfitEntry(date: currentDate, recommendation: recommendation)
        entries.append(entry)
        
        // 设置刷新策略：每小时刷新一次
        let refreshDate = Calendar.current.date(byAdding: .hour, value: 1, to: currentDate)!
        let timeline = Timeline(entries: entries, policy: .after(refreshDate))
        completion(timeline)
    }
    
    private func fetchLatestRecommendation() -> OutfitRecommendation? {
        // 这里为了演示，我们尝试获取最近一次的穿搭记录作为推荐展示
        // 理想情况下，主 App 应该计算好推荐并存储到 UserDefaults 或 Core Data 的特定表供 Widget 读取
        // 这里简化逻辑：获取最近一条 OutfitRecord 并转为 Recommendation 模型用于展示
        
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<OutfitRecord> = OutfitRecord.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \OutfitRecord.date, ascending: false)]
        request.fetchLimit = 1
        
        do {
            if let record = try context.fetch(request).first, let items = record.items?.allObjects as? [ClothingItem] {
                // 将 Record 转换为 Recommendation 结构用于显示
                return OutfitRecommendation(items: items, reason: record.note ?? "今日穿搭", score: 100)
            }
        } catch {
            print("Widget fetch error: \(error)")
        }
        return nil
    }
}
