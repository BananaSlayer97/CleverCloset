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
        ZStack {
            // Global Mesh Gradient Background is behind this view in ContentView
            Color.clear
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header Area
                    HStack {
                        Text("Settings")
                            .font(AppFonts.title(32))
                            .foregroundStyle(Material.thick) // Glassy text
                            .overlay(Text("Settings").font(AppFonts.title(32)).foregroundStyle(.primary))
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)
                    
                    // Weather Section
                    GlassEffectContainer(spacing: 16) {
                        SectionHeader(title: "Weather Service", icon: "cloud.sun.fill")
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("OpenWeatherMap API Key")
                                .font(AppFonts.body())
                                .foregroundColor(.secondary)
                            SecureField("Enter API Key", text: $weatherAPIKey)
                                .textFieldStyle(GlassTextFieldStyle())
                        }
                        
                        Link(destination: URL(string: "https://openweathermap.org/api")!) {
                            HStack {
                                Text("Get Free API Key")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .font(AppFonts.caption())
                            .foregroundColor(AppColors.primary)
                        }
                    }
                    
                    // AI Section
                    GlassEffectContainer(spacing: 16) {
                        SectionHeader(title: "AI Recognition", icon: "brain.head.profile")
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Provider")
                                .font(AppFonts.body())
                                .foregroundColor(.secondary)
                            
                            Picker("", selection: $selectedProvider) {
                                ForEach(AIProvider.allCases) { Text($0.displayName).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                        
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
                    GlassEffectContainer(spacing: 16) {
                        SectionHeader(title: "Data Management", icon: "externaldrive.fill")
                        
                        HStack(spacing: 16) {
                            Button(action: prepareBackup) {
                                Label("Backup", systemImage: "arrow.down.doc")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(AppColors.primary.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: { showRestoreImporter = true }) {
                                Label("Restore", systemImage: "arrow.up.doc")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.red.opacity(0.1))
                                    .foregroundColor(.red)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    
                    // About
                    GlassEffectContainer(spacing: 12) {
                        SectionHeader(title: "About", icon: "info.circle.fill")
                        InfoRow("Version", value: "2.1.0 Hyper-Real")
                        InfoRow("Build", value: "2026")
                        Text("Designed with ❤️ & AI")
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
                Button("Save") { saveSettings() }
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
        .alert("Confirm Restore?", isPresented: $showRestoreConfirmAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Restore", role: .destructive) { if let url = selectedRestoreURL { performRestore(from: url) } }
        } message: { Text("Restoring will overwrite current data. This cannot be undone.") }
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
