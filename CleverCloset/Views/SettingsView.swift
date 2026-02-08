//
//  SettingsView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI

struct SettingsView: View {
    @State private var weatherAPIKey = KeychainManager.shared.weatherAPIKey ?? ""
    @State private var openAIKey = KeychainManager.shared.openAIKey ?? ""
    @State private var showSaveAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        Form {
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
            
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("OpenAI API Key")
                        .font(AppFonts.headline())
                    
                    SecureField("输入 API Key", text: $openAIKey)
                        .textFieldStyle(.roundedBorder)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "info.circle")
                            .font(.caption)
                        Link("获取 API Key", destination: URL(string: "https://platform.openai.com/api-keys")!)
                            .font(AppFonts.caption())
                    }
                    .foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            } header: {
                SectionHeader("AI 识别", icon: "brain")
            }
            
            Section {
                VStack(spacing: 12) {
                    InfoRow("版本", value: "1.0.0")
                    InfoRow("构建号", value: "1")
                }
            } header: {
                SectionHeader("关于", icon: "info.circle")
            }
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
        .alert("提示", isPresented: $showSaveAlert) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }
    
    private func saveSettings() {
        // 保存天气 API Key
        if !weatherAPIKey.isEmpty {
            KeychainManager.shared.weatherAPIKey = weatherAPIKey
        } else {
            KeychainManager.shared.weatherAPIKey = nil
        }
        
        // 保存 OpenAI Key
        if !openAIKey.isEmpty {
            KeychainManager.shared.openAIKey = openAIKey
        } else {
            KeychainManager.shared.openAIKey = nil
        }
        
        alertMessage = "设置已保存"
        showSaveAlert = true
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
