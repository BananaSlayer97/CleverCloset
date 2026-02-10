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

// MARK: - 主题管理器

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    @Published var colorScheme: ColorScheme? = nil // nil = 跟随系统
    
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

// MARK: - 触觉反馈管理器

class HapticManager {
    static let shared = HapticManager()
    
    private init() {}
    
    func light() {
        #if os(macOS)
        play(.generic)
        #else
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
    
    func medium() {
        #if os(macOS)
        play(.alignment)
        #else
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }
    
    func heavy() {
        #if os(macOS)
        play(.levelChange)
        #else
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        #endif
    }
    
    func selection() {
        #if os(macOS)
        play(.generic)
        #else
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }
    
    func success() {
        #if os(macOS)
        play(.generic)
        #else
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }
    
    func error() {
        #if os(macOS)
        play(.alignment)
        #else
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        #endif
    }
    
    // MARK: - Cross-platform Pattern Support
    
    enum HapticPattern {
        case generic, alignment, levelChange
        
        #if os(macOS)
        var nsPattern: NSHapticFeedbackManager.FeedbackPattern {
            switch self {
            case .generic: return .generic
            case .alignment: return .alignment
            case .levelChange: return .levelChange
            }
        }
        #endif
    }
    
    func play(_ pattern: HapticPattern) {
        #if os(macOS)
        NSHapticFeedbackManager.defaultPerformer.perform(pattern.nsPattern, performanceTime: .now)
        #else
        switch pattern {
        case .generic: selection()
        case .alignment: medium()
        case .levelChange: heavy()
        }
        #endif
    }
}

// MARK: - 调色板

enum AppColors {
    static let primary = Color(hex: "5E72E4")
    static let secondary = Color(hex: "2DCE89")
    static let accent = Color(hex: "FB6340")
    
    static let gradientPrimary = LinearGradient(
        colors: [Color(hex: "667EEA"), Color(hex: "764BA2")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let gradientSecondary = LinearGradient(
        colors: [Color(hex: "11998E"), Color(hex: "38EF7D")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let gradientWarm = LinearGradient(
        colors: [Color(hex: "F093FB"), Color(hex: "F5576C")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let gradientCool = LinearGradient(
        colors: [Color(hex: "4FACFE"), Color(hex: "00F2FE")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let success = Color(hex: "2DCE89")
    static let warning = Color(hex: "FB6340")
    static let danger = Color(hex: "F5365C")
    static let info = Color(hex: "11CDEF")
    
    #if os(macOS)
    static var cardBackground: Color { Color(NSColor.controlBackgroundColor) }
    static var surfaceBackground: Color { Color(NSColor.windowBackgroundColor) }
    static var textPrimary: Color { Color(NSColor.labelColor) }
    static var textSecondary: Color { Color(NSColor.secondaryLabelColor) }
    static var separator: Color { Color(NSColor.separatorColor) }
    #else
    static var cardBackground: Color { Color(UIColor.secondarySystemGroupedBackground) }
    static var surfaceBackground: Color { Color(UIColor.systemBackground) }
    static var textPrimary: Color { Color(UIColor.label) }
    static var textSecondary: Color { Color(UIColor.secondaryLabel) }
    static var separator: Color { Color(UIColor.separator) }
    #endif
}

// MARK: - 字体

enum AppFonts {
    static func title(_ size: CGFloat = 24) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func headline(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .default) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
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
