//
//  Persistence.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // 示例数据
        let categories: [(ClothingCategory, String)] = [
            (.top, ClothingSubCategory.tShirt.identifier),
            (.top, ClothingSubCategory.shirt.identifier),
            (.bottom, ClothingSubCategory.jeans.identifier),
            (.outer, ClothingSubCategory.jacket.identifier),
            (.shoes, ClothingSubCategory.sneakers.identifier)
        ]
        
        let seasons = [["summer"], ["spring", "autumn"], ["spring", "summer", "autumn"], ["spring", "autumn"], ["spring", "summer", "autumn", "winter"]]
        let colors = [["white"], ["blue"], ["blue"], ["black"], ["white", "black"]]
        let materials = [["cotton"], ["cotton"], ["denim"], ["polyester"], ["leather", "rubber"]]
        let brands = ["Uniqlo", "MUJI", "Levi's", "Nike", "Adidas"]
        let prices = [99.0, 299.0, 499.0, 599.0, 799.0]
        
        for i in 0..<5 {
            let item = ClothingItem.create(in: viewContext)
            item.category = categories[i].0.identifier
            item.subCategory = categories[i].1
            item.season = seasons[i]
            item.colors = colors[i]
            item.materials = materials[i]
            item.brand = brands[i]
            item.purchaseDate = Calendar.current.date(byAdding: .month, value: -i * 2, to: Date())
            item.purchaseLocation = "线上购买"
            item.price = prices[i]
            item.wearCount = Int32.random(in: 0...20)
            if item.wearCount > 0 {
                item.lastWornAt = Calendar.current.date(byAdding: .day, value: -Int.random(in: 1...30), to: Date())
            }
        }
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    let container: NSPersistentCloudKitContainer

    init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "CleverCloset")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        } else {
            // 配置 CloudKit 同步与 App Group (Widget 共享)
            // 请确保在 Xcode 中添加 App Group Capability 并替换为您实际的 Group ID
            let appGroupID = "group.com.clevercloset"
            
            guard let description = container.persistentStoreDescriptions.first else {
                fatalError("Failed to retrieve a persistent store description.")
            }
            
            // 设置存储路径到共享容器
            // 注意：如果您的开发者账号未配置 App Group，这会导致崩溃 (Error 512)。
            // 为了保证 App 能运行，我们先注释掉这部分。如果您需要 Widget 功能，请确保在开发者后台配置了 Group ID，并取消注释。
            /*
            if let sharedContainerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
                let storeURL = sharedContainerURL.appendingPathComponent("CleverCloset.sqlite")
                description.url = storeURL
            } else {
                print("⚠️ Warning: App Group \(appGroupID) not found. Falling back to default container.")
                // Fallback to default, do not crash
            }
            */
            
            // 启用持久化历史记录跟踪（CloudKit 同步必须）
            description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
            // 接收远程变更通知
            description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
        }
        
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        
        // 自动合并来自父上下文（同步）的更改
        container.viewContext.automaticallyMergesChangesFromParent = true
        // 设置合并策略：内存中的对象优先（也可以选择数据库优先，视需求而定）
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
}
