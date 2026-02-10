//
//  SettingsComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - AI 提供商配置视图
struct AIProviderConfigView: View {
    let provider: AIProvider
    @Binding var apiKey: String
    @Binding var model: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("API Key").font(AppFonts.headline())
                SecureField("输入 API Key", text: $apiKey).textFieldStyle(.roundedBorder)
                if let helpURL = provider.helpURL {
                    Label {
                        Link("获取 \(provider.displayName) API Key", destination: helpURL).font(AppFonts.caption())
                    } icon: { Image(systemName: "info.circle").font(.caption) }
                    .foregroundColor(.secondary)
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("模型").font(AppFonts.headline())
                Picker("", selection: $model) {
                    ForEach(provider.availableModels, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading)
                Text("默认: \(provider.defaultModel)").font(AppFonts.caption()).foregroundColor(.secondary)
            }
            
            HStack {
                Image(systemName: apiKey.isEmpty ? "exclamationmark.circle" : "checkmark.circle.fill")
                Text(apiKey.isEmpty ? "未配置" : "已配置")
            }
            .font(AppFonts.caption()).foregroundColor(apiKey.isEmpty ? .orange : .green)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 视觉设置部分
struct VisualSettingsSection: View {
    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(L10n.Settings.Theme.title)
                        .font(AppFonts.body())
                        .foregroundColor(.secondary)
                    Spacer()
                    Picker("", selection: Binding(
                        get: { ThemeManager.shared.currentTheme },
                        set: { ThemeManager.shared.currentTheme = $0 }
                    )) {
                        ForEach(ThemeType.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Divider()
                
                Toggle("动态网格背景", isOn: Binding(
                    get: { ThemeManager.shared.enableMeshGradient },
                    set: { ThemeManager.shared.enableMeshGradient = $0 }
                )).toggleStyle(.switch)
                
                Divider()
                
                sliderRow(title: "玻璃透明度", value: Binding(get: { ThemeManager.shared.glassOpacity }, set: { ThemeManager.shared.glassOpacity = $0 }), range: 0.1...1.0, format: "%.0f%%", multiplier: 100)
                sliderRow(title: "视觉保真度", value: Binding(get: { ThemeManager.shared.glassBlurIntensity }, set: { ThemeManager.shared.glassBlurIntensity = $0 }), range: 0.5...2.0, format: "%.1fx")
                sliderRow(title: "玻璃颗粒感", value: Binding(get: { ThemeManager.shared.glassNoiseIntensity }, set: { ThemeManager.shared.glassNoiseIntensity = $0 }), range: 0.0...0.1, format: "%.3f")
            }
            .padding(.vertical, 8)
        } header: {
            SectionHeader("外观与视觉", icon: "paintbrush.pointed.fill")
        } footer: {
            Text("调整 Liquid Glass 2.0 的渲染细节。降低保真度可显著减少 GPU 占用并延长电池寿命。")
        }
    }
    
    private func sliderRow(title: String, value: Binding<Double>, range: ClosedRange<Double>, format: String, multiplier: Double = 1.0) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: format, value.wrappedValue * multiplier)).font(AppFonts.mono(12)).foregroundColor(.secondary)
            }
            Slider(value: value, in: range)
        }
    }
}

// MARK: - 数据管理部分
struct DataManagementSection: View {
    var onExport: () -> Void
    var onRestore: () -> Void
    
    var body: some View {
        Section {
            VStack(spacing: 12) {
                Button(action: onExport) {
                    Label("导出备份", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                
                Divider()
                
                Button(action: onRestore) {
                    Label("从备份恢复", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain).foregroundColor(.red)
            }
            .padding(.vertical, 4)
        } header: {
            SectionHeader("数据管理", icon: "externaldrive")
        } footer: {
            Text("备份文件包含您的所有衣物数据和图片。恢复备份可能会覆盖现有数据。").font(.caption).foregroundColor(.secondary)
        }
    }
}
