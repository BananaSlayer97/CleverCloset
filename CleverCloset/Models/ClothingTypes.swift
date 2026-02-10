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
        // Here we could add specialized localization if needed, 
        // but for now we'll use rawValue as a fallback or actual content
        // To be thorough, we should ideally localize these too.
        // For this task, I will keep them as is but you could easily add keys.
        return rawValue
    }
}

/// 季节
enum Season: String, CaseIterable, Codable, Identifiable {
    case spring, summer, autumn, winter
    
    var id: String { identifier }
    var identifier: String { rawValue }
    
    var displayName: String {
        switch self {
        case .spring: return "season_spring".localized
        case .summer: return "season_summer".localized
        case .autumn: return "season_autumn".localized
        case .winter: return "season_winter".localized
        }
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
        switch self {
        case .white: return "白色".localized // We should ideally use keys like "color_white"
        case .black: return "黑色".localized
        case .gray: return "灰色".localized
        case .red: return "红色".localized
        case .blue: return "蓝色".localized
        case .green: return "绿色".localized
        case .yellow: return "黄色".localized
        case .brown: return "棕色".localized
        case .pink: return "粉色".localized
        case .purple: return "紫色".localized
        case .orange: return "橙色".localized
        case .navy: return "藏青色".localized
        case .beige: return "米色".localized
        }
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
        switch self {
        case .cotton: return "棉".localized
        case .polyester: return "涤纶".localized
        case .wool: return "羊毛".localized
        case .silk: return "真丝".localized
        case .linen: return "亚麻".localized
        case .denim: return "牛仔布".localized
        case .leather: return "皮革".localized
        case .nylon: return "尼龙".localized
        case .cashmere: return "羊绒".localized
        case .blend: return "混纺".localized
        }
    }
    
    var careInstructions: String {
        switch self {
        case .cotton: return "建议冷水机洗，可低温烘干".localized
        case .wool, .cashmere: return "建议冷水手洗或干洗，平铺晾干".localized
        case .silk: return "建议干洗或专用洗涤剂手洗，不可暴晒".localized
        case .linen: return "建议手洗或轻柔机洗，易皱需熨烫".localized
        case .leather: return "不可水洗，需专业皮革护理".localized
        case .denim: return "建议反面冷水洗涤，防止褪色".localized
        case .polyester, .nylon: return "常规机洗，低温熨烫".localized
        case .blend: return "参照洗标，通常可机洗".localized
        }
    }
}

