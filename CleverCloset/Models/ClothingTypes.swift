//
//  ClothingTypes.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation

/// 衣物主类别
enum ClothingCategory: String, CaseIterable, Codable {
    case top, bottom, dress, outer, shoes, accessory
    
    var identifier: String { rawValue }
    
    var displayName: String {
        switch self {
        case .top: return "category_top".localized
        case .bottom: return "category_bottom".localized
        case .dress: return "category_dress".localized
        case .outer: return "category_outerwear".localized
        case .shoes: return "category_shoes".localized
        case .accessory: return "category_accessory".localized
        }
    }
    
    static func from(identifier: String) -> ClothingCategory? {
        return allCases.first { $0.identifier == identifier }
    }
    
    var subCategories: [ClothingSubCategory] {
        switch self {
        case .top:
            return [.tShirt, .shirt, .sweater, .hoodie, .vest, .tank]
        case .bottom:
            return [.jeans, .trousers, .shorts, .slacks, .leggings]
        case .dress:
            return [.dress, .skirt, .pleatedSkirt, .aLineSkirt]
        case .outer:
            return [.jacket, .coat, .downJacket, .trenchCoat]
        case .shoes:
            return [.sneakers, .boots, .sandals, .heels, .loafers]
        case .accessory:
            return []
        }
    }
}

/// 衣物子类别
enum ClothingSubCategory: String, CaseIterable, Codable {
    // 上衣
    case tShirt, shirt, sweater, hoodie, vest, tank
    // 裤子
    case jeans, trousers, shorts, slacks, leggings
    // 裙装
    case dress, skirt, pleatedSkirt, aLineSkirt
    // 外套
    case jacket, coat, downJacket, trenchCoat
    // 鞋子
    case sneakers, boots, sandals, heels, loafers
    
    var identifier: String { rawValue }
    
    var displayName: String {
        "subcategory_\(rawValue)".localized
    }
    
    static func from(identifier: String) -> ClothingSubCategory? {
        return allCases.first { $0.identifier == identifier }
    }
}

/// 季节
enum Season: String, CaseIterable, Codable, Identifiable {
    case spring, summer, autumn, winter
    
    var id: String { identifier }
    var identifier: String { rawValue }
    
    var displayName: String {
        "season_\(rawValue)".localized
    }
    
    static func from(identifier: String) -> Season? {
        return allCases.first { $0.identifier == identifier }
    }
}

/// 常见颜色
enum ClothingColor: String, CaseIterable, Codable, Identifiable {
    case white, black, gray, red, blue, green, yellow, brown, pink, purple, orange, navy, beige
    
    var id: String { identifier }
    var identifier: String { rawValue }
    
    var displayName: String {
        "color_\(rawValue)".localized
    }
    
    static func from(identifier: String) -> ClothingColor? {
        return allCases.first { $0.identifier == identifier }
    }
}

/// 常见材质
enum ClothingMaterial: String, CaseIterable, Codable, Identifiable {
    case cotton, polyester, wool, silk, linen, denim, leather, nylon, cashmere, blend
    
    var id: String { identifier }
    var identifier: String { rawValue }
    
    var displayName: String {
        "material_\(rawValue)".localized
    }
    
    var careInstructions: String {
        "care_instruction_\(rawValue)".localized
    }
    
    static func from(identifier: String) -> ClothingMaterial? {
        return allCases.first { $0.identifier == identifier }
    }
}

