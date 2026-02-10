//
//  DesignSystem.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import Combine
import Foundation

#if os(macOS)
import AppKit
public typealias PlatformImage = NSImage
public typealias PlatformColor = NSColor
#else
import UIKit
public typealias PlatformImage = UIImage
public typealias PlatformColor = UIColor
#endif

extension Image {
    init(platformImage: PlatformImage) {
        #if os(macOS)
        self.init(nsImage: platformImage)
        #else
        self.init(uiImage: platformImage)
        #endif
    }
}

// MARK: - 主题类型

enum ThemeType: String, CaseIterable, Identifiable {
    case premium = "premium"
    case classic = "classic"
    case midnight = "midnight"
    case sunset = "sunset"
    case aurora = "aurora"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .premium: return L10n.Settings.Theme.premium
        case .classic: return L10n.Settings.Theme.classic
        case .midnight: return L10n.Settings.Theme.midnight
        case .sunset: return L10n.Settings.Theme.sunset
        case .aurora: return L10n.Settings.Theme.aurora
        }
    }
}

// MARK: - 主题管理器

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    @Published var colorScheme: ColorScheme? = nil // nil = 跟随系统
    @AppStorage("app_theme") var currentTheme: ThemeType = .premium
    
    // 视觉保真度控制
    @AppStorage("glassOpacity") var glassOpacity: Double = 0.8
    @AppStorage("glassBlurIntensity") var glassBlurIntensity: Double = 1.0
    @AppStorage("glassNoiseIntensity") var glassNoiseIntensity: Double = 0.02
    @AppStorage("enableMeshGradient") var enableMeshGradient: Bool = true
    
    // 全局通知状态
    @Published var toastMessage: String? = nil
    @Published var toastType: ToastType = .info
    
    private init() {}
    
    func showToast(_ message: String, type: ToastType = .info) {
        toastMessage = message
        toastType = type
        
        // 自动隐藏
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            if self.toastMessage == message {
                withAnimation(.spring()) {
                    self.toastMessage = nil
                }
            }
        }
    }
    
    func toggleTheme() {
        if colorScheme == nil {
            colorScheme = .dark
        } else if colorScheme == .dark {
            colorScheme = .light
        } else {
            colorScheme = nil
        }
    }
}

// MARK: - HapticManager moved to Services/HapticManager.swift

// MARK: - 调色板

enum AppColors {
    // Current Theme Accessor
    private static var theme: ThemeType { ThemeManager.shared.currentTheme }
    
    // Premium Palette (Computed based on theme)
    static var primary: Color {
        switch theme {
        case .premium: return Color(hex: "6C5CE7")
        case .classic: return Color(hex: "000000") // Black
        case .midnight: return Color(hex: "0984E3") // Blue
        case .sunset: return Color(hex: "D63031") // Red/Orange
        case .aurora: return Color(hex: "00B894") // Mint
        }
    }
    
    static var secondary: Color {
        switch theme {
        case .premium: return Color(hex: "00CEC9")
        case .classic: return Color(hex: "636E72") // Dark Gray
        case .midnight: return Color(hex: "00CEC9") // Cyan
        case .sunset: return Color(hex: "E17055") // Orange
        case .aurora: return Color(hex: "55EFC4") // Light Mint
        }
    }
    
    static var accent: Color {
        switch theme {
        case .premium: return Color(hex: "FD79A8")
        case .classic: return Color(hex: "B2BEC3") // Light Gray
        case .midnight: return Color(hex: "A29BFE") // Light Purple
        case .sunset: return Color(hex: "FDCB6E") // Yellow
        case .aurora: return Color(hex: "81ECEC") // Aqua
        }
    }
    
    // Gradients (Computed)
    static var gradientPrimary: LinearGradient {
        switch theme {
        case .premium:
            return LinearGradient(colors: [Color(hex: "A9C9FF"), Color(hex: "FFBBEC")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .classic:
            return LinearGradient(colors: [Color(hex: "2D3436"), Color(hex: "636E72")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .midnight:
            return LinearGradient(colors: [Color(hex: "2F3640"), Color(hex: "192A56")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sunset:
            return LinearGradient(colors: [Color(hex: "FBAB7E"), Color(hex: "F7CE68")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .aurora:
            return LinearGradient(colors: [Color(hex: "00B894"), Color(hex: "00D2D3")], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    static var gradientSecondary: LinearGradient {
        switch theme {
        case .premium:
            return LinearGradient(colors: [Color(hex: "85FFBD"), Color(hex: "FFFB7D")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .classic:
            return LinearGradient(colors: [Color(hex: "B2BEC3"), Color(hex: "DFE6E9")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .midnight:
            return LinearGradient(colors: [Color(hex: "40739E"), Color(hex: "487EB0")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sunset:
            return LinearGradient(colors: [Color(hex: "FF9FF3"), Color(hex: "FEC107")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .aurora:
            return LinearGradient(colors: [Color(hex: "55EFC4"), Color(hex: "81ECEC")], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    static var gradientWarm: LinearGradient { AppColors.gradientPrimary } // Fallback or themed
    static var gradientCool: LinearGradient { AppColors.gradientSecondary }
    
    // Status Colors
    static let success = Color(hex: "55EFC4")
    static let warning = Color(hex: "FFEAA7")
    static let danger = Color(hex: "FF7675")
    static let info = Color(hex: "74B9FF")
    
    #if os(macOS)
    static var cardBackground: Color { Color(NSColor.controlBackgroundColor).opacity(0.6) } // Translucent
    static var surfaceBackground: Color { Color.clear } // Clear for mesh background
    static var textPrimary: Color { Color(NSColor.labelColor) }
    static var textSecondary: Color { Color(NSColor.secondaryLabelColor) }
    static var separator: Color { Color(NSColor.separatorColor).opacity(0.5) }
    #else
    static var cardBackground: Color { Color(UIColor.secondarySystemGroupedBackground).opacity(0.6) }
    static var surfaceBackground: Color { Color.clear }
    static var textPrimary: Color { Color(UIColor.label) }
    static var textSecondary: Color { Color(UIColor.secondaryLabel) }
    static var separator: Color { Color(UIColor.separator).opacity(0.5) }
    #endif
}

// MARK: - 字体

enum AppFonts {
    // Luxury / Editorial Style
    static func title(_ size: CGFloat = 24) -> Font { .system(size: size, weight: .bold, design: .serif) }
    static func headline(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .medium, design: .rounded) } // Keep rounded for friendly UI elements
    static func subheadline(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .serif) } // New for subtitles
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .default) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .default) }
    static func mono(_ size: CGFloat = 14) -> Font { .system(size: size, weight: .regular, design: .monospaced) }
}

// MARK: - 动画

enum AppAnimations {
    static let spring = Animation.spring(response: 0.4, dampingFraction: 0.75)
    static let quick = Animation.easeOut(duration: 0.2)
    static let smooth = Animation.easeInOut(duration: 0.3)
    static let bouncy = Animation.spring(response: 0.5, dampingFraction: 0.6)
    static let slow = Animation.easeInOut(duration: 0.5)
    static let elastic = Animation.interpolatingSpring(stiffness: 120, damping: 10)
    static let liquid = Animation.spring(response: 0.6, dampingFraction: 0.8)
}

// MARK: - 颜色辅助映射

enum ColorMapping {
    static func color(for identifier: String) -> Color {
        switch identifier {
        case "white": return .white
        case "black": return Color(hex: "1C1C1E")
        case "gray": return .gray
        case "red": return Color(hex: "FF3B30")
        case "blue": return Color(hex: "007AFF")
        case "green": return Color(hex: "34C759")
        case "yellow": return Color(hex: "FFCC00")
        case "brown": return Color(hex: "A2845E")
        case "pink": return Color(hex: "FF2D55")
        case "purple": return Color(hex: "AF52DE")
        case "orange": return Color(hex: "FF9500")
        case "navy": return Color(hex: "000080")
        case "beige": return Color(hex: "F5F5DC")
        default: return .gray
        }
    }
    
    static func foregroundColor(for identifier: String) -> Color {
        switch identifier {
        case "white", "beige", "yellow": return .black
        default: return .white
        }
    }
}

// MARK: - 平台相关工具
enum PlatformUser {
    static var fullName: String {
        #if os(macOS)
        return NSFullUserName()
        #else
        return "Clever User"
        #endif
    }
}
// MARK: - 视觉组件


// MARK: - 阴影系统

struct AppShadows {
    static let small = ShadowStyle(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
    static let medium = ShadowStyle(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)
    static let large = ShadowStyle(color: .black.opacity(0.15), radius: 16, x: 0, y: 8)
    static let float = ShadowStyle(color: .black.opacity(0.2), radius: 24, x: 0, y: 12)
}

struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

extension ShadowStyle {
    static let small = AppShadows.small
    static let medium = AppShadows.medium
    static let large = AppShadows.large
    static let float = AppShadows.float
}

extension View {
    func appShadow(_ style: ShadowStyle) -> some View {
        self.shadow(color: style.color, radius: style.radius, x: style.x, y: style.y)
    }
}
