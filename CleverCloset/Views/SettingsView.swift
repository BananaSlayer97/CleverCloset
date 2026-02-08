//
//  SettingsView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @State private var weatherAPIKey = KeychainManager.shared.weatherAPIKey ?? ""
    @State private var showSaveAlert = false
    @State private var alertMessage = ""
    
    // AI 提供商
    @State private var selectedProvider = AIConfigManager.shared.currentProvider
    @State private var aiConfigs: [AIProvider: EditableAIConfig] = [:]
    
    // 备份与恢复
    @State private var showBackupExporter = false
    @State private var showRestoreImporter = false
    @State private var backupDocument: BackupDocument?
    @State private var showRestoreConfirmAlert = false
    @State private var selectedRestoreURL: URL?
    @State private var isRestoring = false
    
    var body: some View {
        Form {
            // 天气服务
            weatherSection
            
            // AI 服务
            aiSection
            
            // 外观与视觉 (Phase 9)
            visualSection
            
            // 数据管理
            dataManagementSection
            
            // 关于
            aboutSection
        }
        .formStyle(.grouped)
        .navigationTitle("设置")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("保存") {
                    saveSettings()
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primary)
            }
        }
        .onAppear {
            loadAIConfigs()
        }
        .alert("提示", isPresented: $showSaveAlert) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
        // 导出文件
        .fileExporter(
            isPresented: $showBackupExporter,
            document: backupDocument,
            contentType: .zip,
            defaultFilename: "CleverCloset_Backup_\(dateFormatter.string(from: Date()))"
        ) { result in
            switch result {
            case .success(let url):
                alertMessage = "备份已导出至: \(url.lastPathComponent)"
                showSaveAlert = true
            case .failure(let error):
                alertMessage = "导出失败: \(error.localizedDescription)"
                showSaveAlert = true
            }
        }
        // 导入文件
        .fileImporter(
            isPresented: $showRestoreImporter,
            allowedContentTypes: [.zip],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    selectedRestoreURL = url
                    showRestoreConfirmAlert = true
                }
            case .failure(let error):
                alertMessage = "选择文件失败: \(error.localizedDescription)"
                showSaveAlert = true
            }
        }
        // 恢复确认
        .alert("确认恢复备份？", isPresented: $showRestoreConfirmAlert) {
            Button("取消", role: .cancel) {}
            Button("恢复", role: .destructive) {
                if let url = selectedRestoreURL {
                    performRestore(from: url)
                }
            }
        } message: {
            Text("恢复备份将覆盖当前的衣橱数据（图片将被合并）。此操作不可撤销。\n建议先导出当前数据作为备份。")
        }
        // 恢复中 Loading
        .overlay {
            if isRestoring {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .controlSize(.large)
                        Text("正在恢复数据...")
                            .foregroundStyle(.white)
                            .font(.headline)
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .cornerRadius(12)
                }
            }
        }
    }
    
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmm"
        return formatter
    }
    
    // MARK: - 天气服务
    
    private var weatherSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("OpenWeatherMap API Key")
                    .font(AppFonts.headline())
                
                SecureField("输入 API Key", text: $weatherAPIKey)
                    .textFieldStyle(.roundedBorder)
                
                HStack(spacing: 4) {
                    Image(systemName: "info.circle")
                        .font(.caption)
                    Link("获取免费 API Key", destination: URL(string: "https://openweathermap.org/api")!)
                        .font(AppFonts.caption())
                }
                .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
        } header: {
            SectionHeader("天气服务", icon: "cloud.sun")
        }
    }
    
    // MARK: - AI 服务
    
    private var aiSection: some View {
        Section {
            // 提供商选择
            VStack(alignment: .leading, spacing: 12) {
                Text("选择 AI 提供商")
                    .font(AppFonts.headline())
                
                Picker("", selection: $selectedProvider) {
                    ForEach(AIProvider.allCases) { provider in
                        Text(provider.displayName)
                            .tag(provider)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            .padding(.vertical, 8)
            
            // 当前提供商配置
            if let config = aiConfigs[selectedProvider] {
                aiProviderConfigView(for: selectedProvider, config: config)
            }
        } header: {
            SectionHeader("AI 识别", icon: "brain")
        }
    }
    
    private func aiProviderConfigView(for provider: AIProvider, config: EditableAIConfig) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // API Key
            VStack(alignment: .leading, spacing: 8) {
                Text("API Key")
                    .font(AppFonts.headline())
                
                SecureField("输入 API Key", text: Binding(
                    get: { aiConfigs[provider]?.apiKey ?? "" },
                    set: { aiConfigs[provider]?.apiKey = $0 }
                ))
                .textFieldStyle(.roundedBorder)
                
                if let helpURL = provider.helpURL {
                    HStack(spacing: 4) {
                        Image(systemName: "info.circle")
                            .font(.caption)
                        Link("获取 \(provider.displayName) API Key", destination: helpURL)
                            .font(AppFonts.caption())
                    }
                    .foregroundColor(.secondary)
                }
            }
            
            // 模型选择下拉框
            VStack(alignment: .leading, spacing: 8) {
                Text("模型")
                    .font(AppFonts.headline())
                
                Picker("", selection: Binding(
                    get: { 
                        let model = aiConfigs[provider]?.model ?? ""
                        return model.isEmpty ? provider.defaultModel : model
                    },
                    set: { aiConfigs[provider]?.model = $0 }
                )) {
                    ForEach(provider.availableModels, id: \.self) { model in
                        Text(model).tag(model)
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Text("默认: \(provider.defaultModel)")
                    .font(AppFonts.caption())
                    .foregroundColor(.secondary)
            }
            
            // 配置状态
            HStack {
                if !config.apiKey.isEmpty {
                    Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    Text("已配置")
                        .foregroundColor(.green)
                } else {
                    Image(systemName: "exclamationmark.circle")
                    .foregroundColor(.orange)
                    Text("未配置")
                        .foregroundColor(.orange)
                }
            }
            .font(AppFonts.caption())
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - 外观与视觉 (Phase 9)
    
    private var visualSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 16) {
                // 动态背景开关
                Toggle("动态网格背景", isOn: Binding(
                    get: { ThemeManager.shared.enableMeshGradient },
                    set: { ThemeManager.shared.enableMeshGradient = $0 }
                ))
                .toggleStyle(.switch)
                
                Divider()
                
                // 玻璃不透明度
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("玻璃透明度")
                        Spacer()
                        Text("\(Int(ThemeManager.shared.glassOpacity * 100))%")
                            .font(AppFonts.mono(12))
                            .foregroundColor(.secondary)
                    }
                    Slider(value: Binding(
                        get: { ThemeManager.shared.glassOpacity },
                        set: { ThemeManager.shared.glassOpacity = $0 }
                    ), in: 0.1...1.0)
                }
                
                // 模糊/阴影强度
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("视觉保真度 (模糊与阴影)")
                        Spacer()
                        Text(String(format: "%.1fx", ThemeManager.shared.glassBlurIntensity))
                            .font(AppFonts.mono(12))
                            .foregroundColor(.secondary)
                    }
                    Slider(value: Binding(
                        get: { ThemeManager.shared.glassBlurIntensity },
                        set: { ThemeManager.shared.glassBlurIntensity = $0 }
                    ), in: 0.5...2.0)
                }
                
                // 颗粒感级别
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("玻璃颗粒感 (Texture)")
                        Spacer()
                        Text(String(format: "%.3f", ThemeManager.shared.glassNoiseIntensity))
                            .font(AppFonts.mono(12))
                            .foregroundColor(.secondary)
                    }
                    Slider(value: Binding(
                        get: { ThemeManager.shared.glassNoiseIntensity },
                        set: { ThemeManager.shared.glassNoiseIntensity = $0 }
                    ), in: 0.0...0.1)
                }
            }
            .padding(.vertical, 8)
        } header: {
            SectionHeader("外观与视觉", icon: "paintbrush.pointed.fill")
        } footer: {
            Text("调整 Liquid Glass 2.0 的渲染细节。降低保真度可显著减少 GPU 占用并延长电池寿命。")
        }
    }
    
    // MARK: - 数据管理
    
    private var dataManagementSection: some View {
        Section {
            VStack(spacing: 12) {
                Button {
                    prepareBackup()
                } label: {
                    HStack {
                        Label("导出备份", systemImage: "square.and.arrow.up")
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                
                Divider()
                
                Button {
                    showRestoreImporter = true
                } label: {
                    HStack {
                        Label("从备份恢复", systemImage: "square.and.arrow.down")
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
            .padding(.vertical, 4)
        } header: {
            SectionHeader("数据管理", icon: "externaldrive")
        } footer: {
            Text("备份文件包含您的所有衣物数据和图片。恢复备份可能会覆盖现有数据。")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - 关于
    
    private var aboutSection: some View {
        Section {
            VStack(spacing: 12) {
                InfoRow("版本", value: "1.0.0")
                InfoRow("构建号", value: "1")
            }
        } header: {
            SectionHeader("关于", icon: "info.circle")
        }
    }
    
    // MARK: - 逻辑处理
    
    private func loadAIConfigs() {
        for provider in AIProvider.allCases {
            let config = AIConfigManager.shared.getConfig(for: provider)
            aiConfigs[provider] = EditableAIConfig(
                apiKey: config.apiKey,
                apiURL: config.apiURL ?? "",
                model: config.model ?? ""
            )
        }
    }
    
    private func saveSettings() {
        // 保存天气 API Key
        if !weatherAPIKey.isEmpty {
            KeychainManager.shared.weatherAPIKey = weatherAPIKey
        } else {
            KeychainManager.shared.weatherAPIKey = nil
        }
        
        // 保存当前选择的提供商
        AIConfigManager.shared.currentProvider = selectedProvider
        
        // 保存所有 AI 配置
        for (provider, config) in aiConfigs {
            AIConfigManager.shared.setAPIKey(config.apiKey, for: provider)
            AIConfigManager.shared.setAPIURL(config.apiURL.isEmpty ? nil : config.apiURL, for: provider)
            AIConfigManager.shared.setModel(config.model.isEmpty ? nil : config.model, for: provider)
        }
        
        alertMessage = "设置已保存"
        showSaveAlert = true
    }
    
    private func prepareBackup() {
        do {
            let wrapper = try BackupService.shared.exportBackup()
            self.backupDocument = BackupDocument(fileWrapper: wrapper)
            self.showBackupExporter = true
        } catch {
            alertMessage = "准备备份失败: \(error.localizedDescription)"
            showSaveAlert = true
        }
    }
    
    private func performRestore(from url: URL) {
        isRestoring = true
        
        Task {
            // 安全访问 URL (需在 Task 内部维持访问权限)
            guard url.startAccessingSecurityScopedResource() else {
                await MainActor.run {
                    isRestoring = false
                    alertMessage = "无法访问选定的文件，请检查权限。"
                    showSaveAlert = true
                }
                return
            }
            
            // 确保任务结束时释放
            defer { url.stopAccessingSecurityScopedResource() }
            
            do {
                try await BackupService.shared.restoreBackup(from: url)
                await MainActor.run {
                    isRestoring = false
                    alertMessage = "恢复成功！建议重启应用以刷新所有数据。"
                    showSaveAlert = true
                }
            } catch {
                await MainActor.run {
                    isRestoring = false
                    alertMessage = "恢复失败: \(error.localizedDescription)"
                    showSaveAlert = true
                }
            }
        }
    }
}

// MARK: - 可编辑 AI 配置

private struct EditableAIConfig {
    var apiKey: String
    var apiURL: String
    var model: String
}

// MARK: - 备份文档类型

struct BackupDocument: FileDocument, @unchecked Sendable {
    static var readableContentTypes: [UTType] { [.zip] }
    
    var fileWrapper: FileWrapper
    
    init(fileWrapper: FileWrapper) {
        self.fileWrapper = fileWrapper
    }
    
    init(configuration: ReadConfiguration) throws {
        self.fileWrapper = configuration.file
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        return fileWrapper
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
