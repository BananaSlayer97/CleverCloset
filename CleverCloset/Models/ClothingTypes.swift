//
//  ClothingTypes.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import Foundation

/// 衣物主类别
enum ClothingCategory: String, CaseIterable, Codable {
    case top = "上衣"
    case bottom = "裤子"
    case dress = "裙装"  // ✨ 新增
    case outer = "外套"
    case shoes = "鞋子"
    case accessory = "配饰"
    
    var identifier: String {
        switch self {
        case .top: return "top"
        case .bottom: return "bottom"
        case .dress: return "dress"  // ✨ 新增
        case .outer: return "outer"
        case .shoes: return "shoes"
        case .accessory: return "accessory"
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
            return [] // 随需添加
        }
    }
}

/// 衣物子类别
enum ClothingSubCategory: String, CaseIterable, Codable {
    // 上衣
    case tShirt = "T恤"
    case shirt = "衬衫"
    case sweater = "毛衣"
    case hoodie = "卫衣"
    case vest = "背心"  // ✨ 新增
    case tank = "吊带"  // ✨ 新增
    
    // 裤子
    case jeans = "牛仔裤"
    case trousers = "休闲裤"
    case shorts = "短裤"
    case slacks = "西裤"  // ✨ 新增
    case leggings = "打底裤"  // ✨ 新增
    
    // 裙装 ✨ 新增分类
    case dress = "连衣裙"
    case skirt = "半身裙"
    case pleatedSkirt = "百褶裙"
    case aLineSkirt = "A字裙"
    
    // 外套
    case jacket = "夹克"
    case coat = "大衣"
    case downJacket = "羽绒服"
    case trenchCoat = "风衣"  // ✨ 新增
    
    // 鞋子
    case sneakers = "运动鞋"
    case boots = "靴子"
    case sandals = "凉鞋"
    case heels = "高跟鞋"  // ✨ 新增
    case loafers = "乐福鞋"  // ✨ 新增
    
    var identifier: String {
        return rawValue
    }
}

/// 季节
enum Season: String, CaseIterable, Codable, Identifiable {
    case spring = "春季"
    case summer = "夏季"
    case autumn = "秋季"
    case winter = "冬季"
    
    var id: String { identifier }
    
    var identifier: String {
        switch self {
        case .spring: return "spring"
        case .summer: return "summer"
        case .autumn: return "autumn"
        case .winter: return "winter"
        }
    }
    
    static func from(identifier: String) -> Season? {
        return allCases.first { $0.identifier == identifier }
    }
}

/// 常见颜色
enum ClothingColor: String, CaseIterable, Codable, Identifiable {
    case white = "白色"
    case black = "黑色"
    case gray = "灰色"
    case red = "红色"
    case blue = "蓝色"
    case green = "绿色"
    case yellow = "黄色"
    case brown = "棕色"
    case pink = "粉色"
    case purple = "紫色"
    case orange = "橙色"
    case navy = "藏青色"
    case beige = "米色"
    
    var id: String { identifier }
    
    var identifier: String {
        switch self {
        case .white: return "white"
        case .black: return "black"
        case .gray: return "gray"
        case .red: return "red"
        case .blue: return "blue"
        case .green: return "green"
        case .yellow: return "yellow"
        case .brown: return "brown"
        case .pink: return "pink"
        case .purple: return "purple"
        case .orange: return "orange"
        case .navy: return "navy"
        case .beige: return "beige"
        }
    }
    
    static func from(identifier: String) -> ClothingColor? {
        return allCases.first { $0.identifier == identifier }
    }
}

/// 常见材质
enum ClothingMaterial: String, CaseIterable, Codable, Identifiable {
    case cotton = "棉"
    case polyester = "涤纶"
    case wool = "羊毛"
    case silk = "真丝"
    case linen = "亚麻"
    case denim = "牛仔布"
    case leather = "皮革"
    case nylon = "尼龙"
    case cashmere = "羊绒"
    case blend = "混纺"
    
    var id: String { identifier }
    
    var identifier: String {
        return rawValue
    }
    
    var careInstructions: String {
        switch self {
        case .cotton: return "建议冷水机洗，可低温烘干"
        case .wool, .cashmere: return "建议冷水手洗或干洗，平铺晾干"
        case .silk: return "建议干洗或专用洗涤剂手洗，不可暴晒"
        case .linen: return "建议手洗或轻柔机洗，易皱需熨烫"
        case .leather: return "不可水洗，需专业皮革护理"
        case .denim: return "建议反面冷水洗涤，防止褪色"
        case .polyester, .nylon: return "常规机洗，低温熨烫"
        case .blend: return "参照洗标，通常可机洗"
        }
    }
}
