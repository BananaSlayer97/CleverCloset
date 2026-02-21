//
//  SettingsView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var weatherAPIKey = KeychainManager.shared.weatherAPIKey ?? ""
    @State private var showSaveAlert = false
    @State private var alertMessage = ""
    
    @ObservedObject private var languageManager = LanguageManager.shared
    
    @State private var selectedProvider = AIConfigManager.shared.currentProvider
    @State private var defaultRecognitionMode = AIConfigManager.shared.defaultRecognitionMode
    @State private var aiConfigs: [AIProvider: EditableAIConfig] = [:]
    
    @AppStorage("isClipboardMonitorEnabled") private var isClipboardMonitorEnabled = true
    
    @State private var showBackupExporter = false
    @State private var showRestoreImporter = false
    @State private var backupDocument: BackupDocument?
    @State private var showRestoreConfirmAlert = false
    @State private var selectedRestoreURL: URL?
    @State private var isRestoring = false
    
    var body: some View {
        ZStack {
            // Global Mesh Gradient Background is behind this view in ContentView
            Color.clear
            
            ScrollView {
                VStack(spacing: 16) {
                    // Header Area
                    HStack {
                        Text(L10n.Settings.title)
                            .font(AppFonts.title(32))
                            .foregroundStyle(Material.thick) // Glassy text
                            .overlay(Text(L10n.Settings.title).font(AppFonts.title(32)).foregroundStyle(.primary))
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)
                    
                    // Weather Section
                    GlassEffectContainer(spacing: 12) {
                        SectionHeader(title: L10n.Settings.weatherService, icon: "cloud.sun.fill")
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.Settings.openWeatherMapApiKey)
                                .font(AppFonts.body())
                                .foregroundColor(.secondary)
                            SecureField(L10n.Settings.enterApiKey, text: $weatherAPIKey)
                                .textFieldStyle(GlassTextFieldStyle())
                        }
                        
                        Link(destination: URL(string: "https://openweathermap.org/api")!) {
                            HStack {
                                Text(L10n.Settings.getFreeApiKey)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .font(AppFonts.caption())
                            .foregroundColor(AppColors.primary)
                        }
                    }
                    
                    // AI Section
                    GlassEffectContainer(spacing: 12) {
                        SectionHeader(title: L10n.Settings.aiRecognition, icon: "brain.head.profile")
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.Settings.provider)
                                .font(AppFonts.body())
                                .foregroundColor(.secondary)
                            
                            Picker("", selection: $selectedProvider) {
                                ForEach(AIProvider.allCases) { Text($0.displayName).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                        
                        Divider().opacity(0.1)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("默认识别模式")
                                .font(AppFonts.body())
                                .foregroundColor(.secondary)
                            
                            Picker("", selection: $defaultRecognitionMode) {
                                Text("本地 Vision").tag(AIConfigManager.RecognitionMode.local)
                                Text("云端 AI").tag(AIConfigManager.RecognitionMode.ai)
                            }
                            .pickerStyle(.segmented)
                        }
                        
                        Divider().opacity(0.1)
                        
                        Toggle("剪贴板极速录入", isOn: $isClipboardMonitorEnabled)
                            .font(AppFonts.body(16))
                            .tint(AppColors.primary)
                        
                        Text("开启后将在您复制图片并打开 App 时自动提醒导入。")
                            .font(AppFonts.caption(12))
                            .foregroundColor(.secondary)
                        
                        if aiConfigs[selectedProvider] != nil {
                            Divider().opacity(0.1)
                            AIProviderConfigView(
                                provider: selectedProvider,
                                apiKey: Binding(get: { aiConfigs[selectedProvider]?.apiKey ?? "" }, set: { aiConfigs[selectedProvider]?.apiKey = $0 }),
                                model: Binding(get: { aiConfigs[selectedProvider]?.model ?? "" }, set: { aiConfigs[selectedProvider]?.model = $0 })
                            )
                        }
                    }
                    
                    // Visual Settings
                    GlassEffectContainer {
                         VisualSettingsSection()
                    }
                    
                    // Data Management
                    GlassEffectContainer(spacing: 12) {
                        SectionHeader(title: L10n.Settings.dataManagement, icon: "externaldrive.fill")
                        
                        HStack(spacing: 12) {
                            Button(action: prepareBackup) {
                                Label(L10n.Settings.backup, systemImage: "arrow.down.doc")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(AppColors.primary.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: { showRestoreImporter = true }) {
                                Label(L10n.Settings.restore, systemImage: "arrow.up.doc")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.red.opacity(0.1))
                                    .foregroundColor(.red)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    
                    // Language & Region
                    GlassEffectContainer(spacing: 12) {
                        SectionHeader(title: L10n.Settings.languageAndRegion, icon: "globe")
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(L10n.Settings.language)
                                    .font(AppFonts.body())
                                    .foregroundColor(.secondary)
                                Spacer()
                                Picker("", selection: $languageManager.selectedLanguage) {
                                    ForEach(LanguageManager.Language.allCases) { lang in
                                        Text(lang.displayName).tag(lang.rawValue)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            
                            Divider().opacity(0.1)
                            
                            HStack {
                                Text(L10n.Settings.currency)
                                    .font(AppFonts.body())
                                    .foregroundColor(.secondary)
                                Spacer()
                                Picker("", selection: AppFormatters.$selectedCurrency) {
                                    ForEach(AppCurrency.allCases) { curr in
                                        Text(curr.displayName).tag(curr)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                        }
                    }
                    
                    // About
                    GlassEffectContainer(spacing: 12) {
                        SectionHeader(title: L10n.Settings.about, icon: "info.circle.fill")
                        InfoRow(L10n.Settings.version, value: "2.1.0 Hyper-Real")
                        InfoRow(L10n.Settings.build, value: "2026")
                        Text(L10n.Settings.designedWithLoveAndAi)
                            .font(AppFonts.caption())
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("") // Hidden for custom header
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(L10n.General.save) { saveSettings() }
                    .buttonStyle(GlossyButtonStyle())
            }
        }
        .onAppear { loadAIConfigs() }
        .alert("Notice", isPresented: $showSaveAlert) { Button("OK", role: .cancel) {} } message: { Text(alertMessage) }
        .fileExporter(isPresented: $showBackupExporter, document: backupDocument, contentType: .zip, defaultFilename: "CleverCloset_Backup_\(Date().formatted(.iso8601))") { result in
            handleExportResult(result)
        }
        .fileImporter(isPresented: $showRestoreImporter, allowedContentTypes: [.zip], allowsMultipleSelection: false) { result in
            handleImportResult(result)
        }
        .alert(L10n.Settings.restoreConfirmTitle, isPresented: $showRestoreConfirmAlert) {
            Button(L10n.General.cancel, role: .cancel) {}
            Button(L10n.Settings.restore, role: .destructive) { if let url = selectedRestoreURL { performRestore(from: url) } }
        } message: { Text(L10n.Settings.restoreConfirmMessage) }
        .overlay { restoreOverlay }
    }
    
    // MARK: - Subcomponents for Glass Settings
    
    struct SectionHeader: View {
        let title: String
        let icon: String
        
        var body: some View {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(AppColors.gradientPrimary)
                    .font(.system(size: 18))
                Text(title)
                    .font(AppFonts.headline(18))
                    .foregroundColor(.primary)
                Spacer()
            }
        }
    }
    
    struct GlassTextFieldStyle: TextFieldStyle {
        func _body(configuration: TextField<Self._Label>) -> some View {
            configuration
                .padding(12)
                .background(Color.white.opacity(0.1))
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.2), lineWidth: 1))
        }
    }
    
    struct GlossyButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(AppColors.primary)
                .foregroundColor(.white)
                .clipShape(Capsule())
                .scaleEffect(configuration.isPressed ? 0.95 : 1)
                .animation(.spring(), value: configuration.isPressed)
                .shadow(color: AppColors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
        }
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
        AIConfigManager.shared.defaultRecognitionMode = defaultRecognitionMode
        for (provider, config) in aiConfigs {
            AIConfigManager.shared.setAPIKey(config.apiKey, for: provider)
            AIConfigManager.shared.setModel(config.model.isEmpty ? nil : config.model, for: provider)
        }
        alertMessage = "设置已保存"; showSaveAlert = true
    }
    
    private func prepareBackup() {
        do {
            let wrapper = try BackupService.shared.exportBackup(context: modelContext)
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
                try await BackupService.shared.restoreBackup(from: url, context: modelContext)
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
