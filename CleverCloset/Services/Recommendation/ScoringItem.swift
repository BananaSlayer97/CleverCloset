//
//  ScoringItem.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import Foundation

/// 推荐计算专用 DTO (解耦 Core Data)
struct ScoringItem: Identifiable, Sendable {
    let id: String
    let category: String // top, bottom, outer
    let subCategory: String // e.g. "T-shirt", "Jeans"
    let materials: [String]
    let price: Double
    let wearCount: Int
    let lastWornDate: Date?
    let color: String? // Hex or Name
    
    // 衍生属性
    var isWarm: Bool {
        let warmMaterials = ["羊毛", "羊绒", "羽绒", "法兰绒", "针织"]
        return materials.contains { m in warmMaterials.contains { m.localizedCaseInsensitiveContains($0) } }
    }
    
    var isCool: Bool {
        let coolMaterials = ["亚麻", "真丝", "雪纺", "蕾丝"]
        return materials.contains { m in coolMaterials.contains { m.localizedCaseInsensitiveContains($0) } }
    }
    
    var isWaterproof: Bool {
        let waterproofMaterials = ["皮", "Gore-Tex", "尼龙", "聚酯纤维"]
        return materials.contains { m in waterproofMaterials.contains { m.localizedCaseInsensitiveContains($0) } }
    }
}
