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
    
    @State private var selectedProvider = AIConfigManager.shared.currentProvider
    @State private var aiConfigs: [AIProvider: EditableAIConfig] = [:]
    
    @State private var showBackupExporter = false
    @State private var showRestoreImporter = false
    @State private var backupDocument: BackupDocument?
    @State private var showRestoreConfirmAlert = false
    @State private var selectedRestoreURL: URL?
    @State private var isRestoring = false
    
    var body: some View {
        Form {
            weatherSection
            aiSection
            VisualSettingsSection()
            DataManagementSection(onExport: prepareBackup, onRestore: { showRestoreImporter = true })
            aboutSection
        }
        .formStyle(.grouped).navigationTitle("设置")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("保存") { saveSettings() }.buttonStyle(.borderedProminent).tint(AppColors.primary)
            }
        }
        .onAppear { loadAIConfigs() }
        .alert("提示", isPresented: $showSaveAlert) { Button("确定", role: .cancel) {} } message: { Text(alertMessage) }
        .fileExporter(isPresented: $showBackupExporter, document: backupDocument, contentType: .zip, defaultFilename: "CleverCloset_Backup_\(Date().formatted(.iso8601))") { result in
            handleExportResult(result)
        }
        .fileImporter(isPresented: $showRestoreImporter, allowedContentTypes: [.zip], allowsMultipleSelection: false) { result in
            handleImportResult(result)
        }
        .alert("确认恢复备份？", isPresented: $showRestoreConfirmAlert) {
            Button("取消", role: .cancel) {}
            Button("恢复", role: .destructive) { if let url = selectedRestoreURL { performRestore(from: url) } }
        } message: { Text("恢复备份将覆盖当前的衣橱数据。此操作不可撤销。建议先导出当前数据。") }
        .overlay { restoreOverlay }
    }
    
    // MARK: - Sections
    
    private var weatherSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("OpenWeatherMap API Key").font(AppFonts.headline())
                SecureField("输入 API Key", text: $weatherAPIKey).textFieldStyle(.roundedBorder)
                Link("获取免费 API Key", destination: URL(string: "https://openweathermap.org/api")!).font(AppFonts.caption()).foregroundColor(.secondary)
            }.padding(.vertical, 8)
        } header: { SectionHeader("天气服务", icon: "cloud.sun") }
    }
    
    private var aiSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Text("选择 AI 提供商").font(AppFonts.headline())
                Picker("", selection: $selectedProvider) {
                    ForEach(AIProvider.allCases) { Text($0.displayName).tag($0) }
                }.pickerStyle(.segmented).labelsHidden()
            }.padding(.vertical, 8)
            
            if aiConfigs[selectedProvider] != nil {
                AIProviderConfigView(
                    provider: selectedProvider,
                    apiKey: Binding(get: { aiConfigs[selectedProvider]?.apiKey ?? "" }, set: { aiConfigs[selectedProvider]?.apiKey = $0 }),
                    model: Binding(get: { aiConfigs[selectedProvider]?.model ?? "" }, set: { aiConfigs[selectedProvider]?.model = $0 })
                )
            }
        } header: { SectionHeader("AI 识别", icon: "brain") }
    }
    
    private var aboutSection: some View {
        Section {
            InfoRow("版本", value: "1.0.0")
            InfoRow("构建号", value: "1")
        } header: { SectionHeader("关于", icon: "info.circle") }
    }
    
    @ViewBuilder
    private var restoreOverlay: some View {
        if isRestoring {
            ZStack {
                Color.black.opacity(0.4).ignoresSafeArea()
                VStack(spacing: 16) { ProgressView().controlSize(.large); Text("正在恢复数据...").foregroundStyle(.white).font(.headline) }
                .padding(24).background(.ultraThinMaterial).cornerRadius(12)
            }
        }
    }
    
    // MARK: - Logic
    
    private func loadAIConfigs() {
        for provider in AIProvider.allCases {
            let config = AIConfigManager.shared.getConfig(for: provider)
            aiConfigs[provider] = EditableAIConfig(apiKey: config.apiKey, apiURL: config.apiURL ?? "", model: config.model ?? "")
        }
    }
    
    private func saveSettings() {
        KeychainManager.shared.weatherAPIKey = weatherAPIKey.isEmpty ? nil : weatherAPIKey
        AIConfigManager.shared.currentProvider = selectedProvider
        for (provider, config) in aiConfigs {
            AIConfigManager.shared.setAPIKey(config.apiKey, for: provider)
            AIConfigManager.shared.setModel(config.model.isEmpty ? nil : config.model, for: provider)
        }
        alertMessage = "设置已保存"; showSaveAlert = true
    }
    
    private func prepareBackup() {
        do {
            let wrapper = try BackupService.shared.exportBackup()
            self.backupDocument = BackupDocument(fileWrapper: wrapper)
            self.showBackupExporter = true
        } catch {
            alertMessage = "导出失败: \(error.localizedDescription)"; showSaveAlert = true
        }
    }
    
    private func handleExportResult(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url): alertMessage = "备份已导出至: \(url.lastPathComponent)"
        case .failure(let error): alertMessage = "导出错误: \(error.localizedDescription)"
        }
        showSaveAlert = true
    }
    
    private func handleImportResult(_ result: Result<[URL], Error>) {
        if case .success(let urls) = result, let url = urls.first {
            selectedRestoreURL = url; showRestoreConfirmAlert = true
        } else if case .failure(let error) = result {
            alertMessage = "导入错误: \(error.localizedDescription)"; showSaveAlert = true
        }
    }
    
    private func performRestore(from url: URL) {
        isRestoring = true
        Task {
            guard url.startAccessingSecurityScopedResource() else { isRestoring = false; return }
            defer { url.stopAccessingSecurityScopedResource() }
            do {
                try await BackupService.shared.restoreBackup(from: url)
                await MainActor.run { isRestoring = false; alertMessage = "恢复成功！建议重启应用。"; showSaveAlert = true }
            } catch {
                await MainActor.run { isRestoring = false; alertMessage = "恢复失败: \(error.localizedDescription)"; showSaveAlert = true }
            }
        }
    }
}

// MARK: - Helper Types

private struct EditableAIConfig {
    var apiKey: String
    var apiURL: String
    var model: String
}

struct BackupDocument: FileDocument, @unchecked Sendable {
    static var readableContentTypes: [UTType] { [.zip] }
    var fileWrapper: FileWrapper
    init(fileWrapper: FileWrapper) { self.fileWrapper = fileWrapper }
    init(configuration: ReadConfiguration) throws { self.fileWrapper = configuration.file }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { return fileWrapper }
}
