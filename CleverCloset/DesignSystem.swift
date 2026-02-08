//
//  DesignSystem.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import Combine

// MARK: - 主题管理器

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    @Published var colorScheme: ColorScheme? = nil // nil = 跟随系统
    
    // 视觉保真度控制 (Phase 9)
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

// MARK: - 触觉反馈管理器 (macOS 适配)

class HapticManager {
    static let shared = HapticManager()
    
    func play(_ pattern: NSHapticFeedbackManager.FeedbackPattern) {
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }
    
    // 快捷分级反馈
    func light() { play(.generic) }
    func medium() { play(.alignment) }
    func heavy() { play(.levelChange) }
    func selection() { play(.generic) }
    func success() { play(.generic) } // macOS feedback is limited, using generic as baseline
    func error() { play(.alignment) }
}

// MARK: - 调色板 (支持深/浅色)

enum AppColors {
    // 主色调
    static let primary = Color(hex: "5E72E4")
    static let secondary = Color(hex: "2DCE89")
    static let accent = Color(hex: "FB6340")
    
    // 渐变色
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
    
    // 语义色 (自动适配深/浅色)
    static let success = Color(hex: "2DCE89")
    static let warning = Color(hex: "FB6340")
    static let danger = Color(hex: "F5365C")
    static let info = Color(hex: "11CDEF")
    
    // 自适应背景色
    static var cardBackground: Color {
        Color(NSColor.controlBackgroundColor)
    }
    
    static var surfaceBackground: Color {
        Color(NSColor.windowBackgroundColor)
    }
    
    static var textPrimary: Color {
        Color(NSColor.labelColor)
    }
    
    static var textSecondary: Color {
        Color(NSColor.secondaryLabelColor)
    }
    
    static var separator: Color {
        Color(NSColor.separatorColor)
    }
}

// MARK: - 字体

enum AppFonts {
    static func title(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    
    static func headline(_ size: CGFloat = 17) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
    
    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    
    static func caption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }
    
    static func mono(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }
}

// MARK: - 动画

enum AppAnimations {
    static let spring = Animation.spring(response: 0.4, dampingFraction: 0.75)
    static let quick = Animation.easeOut(duration: 0.2)
    static let smooth = Animation.easeInOut(duration: 0.3)
    static let bouncy = Animation.spring(response: 0.5, dampingFraction: 0.6)
    static let slow = Animation.easeInOut(duration: 0.5)
    
    // 极致质感曲线 (Phase 12)
    static let elastic = Animation.interpolatingSpring(stiffness: 120, damping: 10)
    static let liquid = Animation.spring(response: 0.6, dampingFraction: 0.8)
}

// MARK: - 卡片样式

struct GlassCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 16
    
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .liquidGlassBackground()
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Liquid Glass 2.0 核心效果

struct LiquidGlassModifier: ViewModifier {
    var radius: CGFloat
    var opacity: Double? = nil
    var borderColor: Color = .white.opacity(0.2)
    var atmosphereTint: Color = .clear
    
    @State private var isHovered = false
    @State private var mouseLocation: CGPoint = .zero
    @Environment(\.colorScheme) var colorScheme
    private var theme: ThemeManager { ThemeManager.shared }
    
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    // 1. 基底模糊 (支持氛围渲染)
                    atmosphereTint
                    
                    VisualEffectView(material: .hudWindow, blendingMode: .withinWindow)
                        .opacity(opacity ?? theme.glassOpacity)
                    
                    // 2. 噪点颗粒感 (纹理)
                    Image(systemName: "circle.fill")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(theme.glassNoiseIntensity)
                        .blendMode(.overlay)
                        
                    // 动态内发光 (Phase 12/13 升级)
                    if isHovered {
                        GeometryReader { geo in
                            Circle()
                                .fill(RadialGradient(
                                    colors: [
                                        (colorScheme == .dark ? Color.white : Color.blue).opacity(isHovered ? 0.18 : 0.05),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 120
                                ))
                                .frame(width: 240, height: 240)
                                // 响应式高光随动 (Phase 13)
                                .offset(
                                    x: (mouseLocation.x - geo.size.width / 2) * 1.2 + geo.size.width / 2 - 120,
                                    y: (mouseLocation.y - geo.size.height / 2) * 1.2 + geo.size.height / 2 - 120
                                )
                                .blur(radius: 25)
                                .blendMode(.screen)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay {
                // 3. 边缘高光 (内发光)
                RoundedRectangle(cornerRadius: radius)
                    .stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(isHovered ? 0.5 : (0.35 * theme.glassBlurIntensity)),
                                .white.opacity(0.05),
                                .black.opacity(0.05),
                                .black.opacity(isHovered ? 0.2 : (0.15 * theme.glassBlurIntensity))
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isHovered ? 1.2 : 0.8
                    )
            }
            // 4. 环境光感阴影
            .shadow(color: .black.opacity(isHovered ? 0.1 : 0.06), radius: isHovered ? 15 : 1, x: 0, y: isHovered ? 10 : 1)
            .shadow(color: .black.opacity(0.12 * theme.glassBlurIntensity), radius: isHovered ? 20 : 12, x: 0, y: isHovered ? 12 : 8)
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    isHovered = true
                    mouseLocation = location
                case .ended:
                    isHovered = false
                }
            }
            .animation(AppAnimations.liquid, value: isHovered)
    }
}

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

// MARK: - Toast 通知组件

enum ToastType {
    case info, success, warning, error
    
    var color: Color {
        switch self {
        case .info: return AppColors.info
        case .success: return AppColors.success
        case .warning: return AppColors.warning
        case .error: return AppColors.danger
        }
    }
    
    var icon: String {
        switch self {
        case .info: return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.circle.fill"
        }
    }
}

struct ToastView: View {
    let message: String
    let type: ToastType
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .foregroundColor(type.color)
                .font(.title3)
            
            Text(message)
                .font(AppFonts.body(14))
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .background(type.color.opacity(0.05))
        .cornerRadius(30)
        .overlay(
            Capsule()
                .stroke(type.color.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

// MARK: - 渐变统计卡片

struct GradientStatCard: View {
    let title: String
    let value: String
    let icon: String
    let gradient: LinearGradient
    
    @State private var isHovered = false
    @State private var appeared = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            Text(value)
                .font(AppFonts.title(32))
                .foregroundColor(.white)
                .contentTransition(.numericText())
            
            Text(title)
                .font(AppFonts.caption())
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 140)
        .background(gradient)
        .cornerRadius(20)
        .shadow(color: .black.opacity(isHovered ? 0.2 : 0.1), radius: isHovered ? 16 : 8, x: 0, y: isHovered ? 8 : 4)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .scaleEffect(appeared ? 1.0 : 0.9)
        .opacity(appeared ? 1.0 : 0.0)
        .animation(AppAnimations.spring, value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear {
            withAnimation(AppAnimations.bouncy.delay(0.1)) {
                appeared = true
            }
        }
    }
}

// MARK: - 排行榜卡片

struct RankingCard<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: Content
    
    @State private var appeared = false
    
    init(title: String, icon: String, iconColor: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(iconColor)
                Text(title)
                    .font(AppFonts.headline())
            }
            
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
        .opacity(appeared ? 1.0 : 0.0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(AppAnimations.smooth.delay(0.2)) {
                appeared = true
            }
        }
    }
}

// MARK: - 悬停效果修饰符

struct HoverEffect: ViewModifier {
    @State private var isHovered = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .shadow(color: .black.opacity(isHovered ? 0.12 : 0.04), radius: isHovered ? 10 : 4, x: 0, y: isHovered ? 5 : 2)
            .animation(AppAnimations.liquid, value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

extension View {
    func divider() -> some View {
        VStack(spacing: 0) {
            self
            Divider()
        }
    }
    
    /// 高级玻璃背景封装 (Liquid Glass 2.0 + Phase 9 Atmosphere)
    func liquidGlassBackground(radius: CGFloat = 16, opacity: Double? = nil, borderColor: Color = .white.opacity(0.2), atmosphereTint: Color = .clear) -> some View {
        modifier(LiquidGlassModifier(radius: radius, opacity: opacity, borderColor: borderColor, atmosphereTint: atmosphereTint))
    }
    
    /// 3D 浮动效果
    func floatingEffect() -> some View {
        self.modifier(FloatingModifier())
    }
    
    /// 通用悬停缩放与阴影效果 (macOS 兼容)
    func ccHoverEffect() -> some View {
        self.modifier(HoverEffect())
    }
    
    /// 触发系统级触感反馈 (Phase 12)
    func hapticFeedback(_ pattern: NSHapticFeedbackManager.FeedbackPattern = .generic) -> some View {
        self.simultaneousGesture(TapGesture().onEnded {
            HapticManager.shared.play(pattern)
        })
    }
    
    /// 脉冲发光效果 (Phase 12)
    func pulseEffect(isActive: Bool = true) -> some View {
        self.modifier(PulseModifier(isActive: isActive))
    }
    
    /// 涟漪扩散动效 (Phase 13)
    func rippleEffect() -> some View {
        self.modifier(RippleModifier())
    }
    
    /// 交互式点击缩放反馈 (Phase 13)
    func ccTapEffect() -> some View {
        self.modifier(TapScaleModifier())
    }
}

struct TapScaleModifier: ViewModifier {
    @State private var isPressed = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.5), value: isPressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in 
                        if !isPressed {
                            HapticManager.shared.light()
                            isPressed = true 
                        }
                    }
                    .onEnded { _ in isPressed = false }
            )
    }
}

struct PulseModifier: ViewModifier {
    let isActive: Bool
    @State private var pulse: CGFloat = 1.0
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(pulse)
            .opacity(2.0 - Double(pulse))
            .onAppear {
                if isActive {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
                        pulse = 1.4
                    }
                }
            }
    }
}

struct RippleModifier: ViewModifier {
    @State private var rippleScale: CGFloat = 1.0
    @State private var rippleOpacity: Double = 0
    
    func body(content: Content) -> some View {
        content
            .overlay {
                Circle()
                    .stroke(AppColors.primary.opacity(rippleOpacity), lineWidth: 1.5)
                    .scaleEffect(rippleScale)
            }
            .onAppear {
                withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                    rippleScale = 2.5
                    rippleOpacity = 0.6
                }
                withAnimation(.easeOut(duration: 1.5).delay(0.3).repeatForever(autoreverses: false)) {
                    rippleOpacity = 0
                }
            }
    }
}

// MARK: - Mesh Gradient (Phase 9)

struct MeshGradientView: View {
    var primaryColor: Color = AppColors.primary
    @State private var t: CGFloat = 0.0
    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private var theme: ThemeManager { ThemeManager.shared }
    
    var body: some View {
        if theme.enableMeshGradient {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    // 在 macOS 上使用 Canvas 模拟 Mesh Gradient 效果 (由于 MeshGradient 是 iOS 18+ 特性)
                    // 我们使用多个弥散性渐变圆来实现类似效果
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    
                    // 背景色
                    context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(AppColors.surfaceBackground))
                    
                    // 动态色块 1
                    drawBlob(in: context, size: size, color: primaryColor.opacity(0.15), 
                            offset: animate(time, speed: 0.4, radius: 100))
                    
                    // 动态色块 2
                    drawBlob(in: context, size: size, color: AppColors.secondary.opacity(0.1), 
                            offset: animate(time, speed: 0.3, radius: 150, phase: .pi))
                    
                    // 动态色块 3
                    drawBlob(in: context, size: size, color: AppColors.accent.opacity(0.1), 
                            offset: animate(time, speed: 0.5, radius: 120, phase: .pi/2))
                }
                .blur(radius: 60)
                .ignoresSafeArea()
            }
        } else {
            AppColors.surfaceBackground
                .ignoresSafeArea()
        }
    }
    
    private func drawBlob(in context: GraphicsContext, size: CGSize, color: Color, offset: CGPoint) {
        let center = CGPoint(x: size.width/2 + offset.x, y: size.height/2 + offset.y)
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - 200, y: center.y - 200, width: 400, height: 400)),
            with: .radialGradient(Gradient(colors: [color, color.opacity(0)]), 
                                center: center, 
                                startRadius: 0, 
                                endRadius: 200)
        )
    }
    
    private func animate(_ time: TimeInterval, speed: Double, radius: CGFloat, phase: Double = 0) -> CGPoint {
        let angle = time * speed + phase
        return CGPoint(x: CGFloat(Foundation.cos(angle)) * radius, y: CGFloat(Foundation.sin(angle)) * radius)
    }
}

// MARK: - 3D 悬浮效果

struct FloatingModifier: ViewModifier {
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    
    func body(content: Content) -> some View {
        content
            .offset(offset)
            .rotation3DEffect(.degrees(rotation), axis: (x: 1, y: 1, z: 0))
            .onHover { hovering in
                withAnimation(.interactiveSpring(response: 0.5, dampingFraction: 0.6)) {
                    offset = hovering ? CGSize(width: -2, height: -4) : .zero
                    rotation = hovering ? 2 : 0
                }
            }
    }
}

// MARK: - 空状态视图

struct EmptyStateView: View {
    let icon: String
    let title: String
    let description: String
    let actionTitle: String?
    let action: (() -> Void)?
    
    init(icon: String, title: String, description: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.icon = icon
        self.title = title
        self.description = description
        self.actionTitle = actionTitle
        self.action = action
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 64))
                .foregroundStyle(
                    LinearGradient(
                        colors: [AppColors.primary, AppColors.secondary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            VStack(spacing: 8) {
                Text(title)
                    .font(AppFonts.headline(20))
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(AppFonts.body())
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                        Text(actionTitle)
                    }
                    .font(AppFonts.headline())
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(AppColors.gradientPrimary)
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
                .ccHoverEffect()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

// MARK: - 骨架屏组件

struct SkeletonView: View {
    @State private var isAnimating = false
    
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(
                LinearGradient(
                    colors: [
                        Color.primary.opacity(0.05),
                        Color.primary.opacity(0.12),
                        Color.primary.opacity(0.05)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .mask(RoundedRectangle(cornerRadius: 8))
            .overlay(
                GeometryReader { geo in
                    Color.white.opacity(0.2)
                        .frame(width: geo.size.width * 0.3)
                        .blur(radius: 20)
                        .offset(x: isAnimating ? geo.size.width : -geo.size.width * 0.5)
                }
            )
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    isAnimating = true
                }
            }
    }
}
// MARK: - 庆祝动效 (Confetti)

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let color: Color
    let shape: AnyView
    var x: CGFloat
    var y: CGFloat
    var rotation: Double
    var scale: CGFloat
    var opacity: Double
}

struct ConfettiView: View {
    @Binding var isPresented: Bool
    @State private var particles: [ConfettiParticle] = []
    
    private let colors: [Color] = [.red, .blue, .green, .yellow, .pink, .purple, .orange]
    private let shapes: [AnyView] = [
        AnyView(Rectangle().frame(width: 8, height: 8)),
        AnyView(Circle().frame(width: 8, height: 8)),
        AnyView(Capsule().frame(width: 10, height: 4))
    ]
    
    var body: some View {
        ZStack {
            if isPresented {
                ForEach(particles) { particle in
                    particle.shape
                        .foregroundColor(particle.color)
                        .scaleEffect(particle.scale)
                        .rotationEffect(.degrees(particle.rotation))
                        .offset(x: particle.x, y: particle.y)
                        .opacity(particle.opacity)
                }
            }
        }
        .onAppear {
            if isPresented {
                triggerParticles()
            }
        }
        .onChange(of: isPresented) { _, newValue in
            if newValue {
                triggerParticles()
            }
        }
    }
    
    private func triggerParticles() {
        particles = (0..<60).map { _ in
            ConfettiParticle(
                color: colors.randomElement() ?? .blue,
                shape: shapes.randomElement() ?? AnyView(Circle()),
                x: 0,
                y: 0,
                rotation: Double.random(in: 0...360),
                scale: CGFloat.random(in: 0.5...1.5),
                opacity: 1.0
            )
        }
        
        for i in 0..<particles.count {
            let angle = Double.random(in: -70...(-110)) * .pi / 180
            let velocity = Double.random(in: 10...30)
            let dx = cos(angle) * velocity
            let dy = sin(angle) * velocity
            
            withAnimation(.easeOut(duration: 2.0)) {
                particles[i].x += dx * 20
                particles[i].y += dy * 20
                particles[i].rotation += Double.random(in: 180...720)
                particles[i].opacity = 0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            isPresented = false
        }
    }
}

extension View {
    func confettiOverlay(isPresented: Binding<Bool>) -> some View {
        ZStack {
            self
            ConfettiView(isPresented: isPresented)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - 图片查看器

struct ImageViewer: View {
    let image: NSImage
    @Binding var isPresented: Bool
    
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(AppAnimations.smooth) {
                        isPresented = false
                    }
                }
            
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            scale = max(1.0, min(5.0, value))
                        }
                )
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            offset = value.translation
                        }
                        .onEnded { _ in
                            withAnimation(AppAnimations.spring) {
                                offset = .zero
                            }
                        }
                )
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                    .padding()
                }
                Spacer()
            }
        }
    }
}

// MARK: - Section 标题

struct SectionHeader: View {
    let title: String
    let icon: String?
    
    init(_ title: String, icon: String? = nil) {
        self.title = title
        self.icon = icon
    }
    
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(AppColors.primary)
            }
            Text(title)
                .font(AppFonts.headline())
            Spacer()
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 信息行

struct InfoRow: View {
    let label: String
    let value: String
    let icon: String?
    let valueColor: Color
    
    init(_ label: String, value: String, icon: String? = nil, valueColor: Color = .primary) {
        self.label = label
        self.value = value
        self.icon = icon
        self.valueColor = valueColor
    }
    
    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(.secondary)
                    .frame(width: 20)
            }
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .foregroundColor(valueColor)
                .fontWeight(.medium)
        }
        .font(AppFonts.body())
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - 颜色映射

enum ColorMapping {
    /// 根据颜色 ID 获取 SwiftUI Color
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
    
    /// 根据颜色判断文字颜色
    static func foregroundColor(for identifier: String) -> Color {
        switch identifier {
        case "white", "beige", "yellow":
            return .black
        default:
            return .white
        }
    }
}

// MARK: - 颜色标签按钮

struct ColorTagButton: View {
    let color: ClothingColor
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(ColorMapping.color(for: color.identifier))
                    .frame(width: 14, height: 14)
                    .overlay(
                        Circle()
                            .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                    )
                
                Text(color.rawValue)
                    .font(AppFonts.caption())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? ColorMapping.color(for: color.identifier).opacity(0.2) : Color.secondary.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? ColorMapping.color(for: color.identifier) : Color.clear, lineWidth: 2)
            )
            .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(AppAnimations.quick, value: isHovered)
        .animation(AppAnimations.quick, value: isSelected)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - 季节标签按钮

struct SeasonTagButton: View {
    let season: Season
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    private var seasonColor: Color {
        switch season {
        case .spring: return Color(hex: "8BC34A")
        case .summer: return Color(hex: "FF9800")
        case .autumn: return Color(hex: "795548")
        case .winter: return Color(hex: "03A9F4")
        }
    }
    
    private var seasonIcon: String {
        switch season {
        case .spring: return "leaf"
        case .summer: return "sun.max"
        case .autumn: return "wind"
        case .winter: return "snowflake"
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: seasonIcon)
                    .font(.system(size: 11))
                    .foregroundColor(isSelected ? seasonColor : .secondary)
                
                Text(season.rawValue)
                    .font(AppFonts.caption())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? seasonColor.opacity(0.15) : Color.secondary.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? seasonColor : Color.clear, lineWidth: 2)
            )
            .foregroundColor(isSelected ? seasonColor : .secondary)
            .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(AppAnimations.quick, value: isHovered)
        .animation(AppAnimations.quick, value: isSelected)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - 材质标签按钮

struct MaterialTagButton: View {
    let material: ClothingMaterial
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            Text(material.rawValue)
                .font(AppFonts.caption())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? AppColors.primary.opacity(0.15) : Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? AppColors.primary : Color.clear, lineWidth: 2)
                )
                .foregroundColor(isSelected ? AppColors.primary : .secondary)
                .scaleEffect(isHovered ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(AppAnimations.quick, value: isHovered)
        .animation(AppAnimations.quick, value: isSelected)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

