//
//  ObjectCaptureContainer.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import RealityKit

#if canImport(RealityKit) && os(iOS)
struct ObjectCaptureContainer: View {
    @Binding var isPresented: Bool
    let itemID: UUID
    var onCaptureComplete: () -> Void
    
    @State private var session: Any? = nil // 使用 Any 避免低版本编译错误
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        ZStack {
            if #available(iOS 17.0, *) {
                if let captureSession = session as? ObjectCaptureSession {
                    ObjectCaptureView(session: captureSession)
                        .edgesIgnoringSafeArea(.all)
                    
                    VStack {
                        HStack {
                            Button("取消") {
                                captureSession.cancel()
                                isPresented = false
                            }
                            .padding()
                            .background(.regularMaterial)
                            .cornerRadius(10)
                            
                            Spacer()
                        }
                        Spacer()
                    }
                    .padding()
                } else {
                    ProgressView("正在初始化扫描器...")
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 50))
                        .foregroundColor(.orange)
                    Text("需要 iOS 17 或更高版本")
                        .font(.headline)
                    Text("3D 物体扫描功能仅在 iOS 17+ 上可用。")
                        .foregroundColor(.secondary)
                    Button("关闭") { isPresented = false }
                }
                .padding()
            }
        }
        .onAppear {
            if #available(iOS 17.0, *) {
                startSession()
            }
        }
        .alert("扫描错误", isPresented: $showError) {
            Button("确定") { isPresented = false }
        } message: {
            Text(errorMessage)
        }
    }
    
    @available(iOS 17.0, *)
    private func startSession() {
        let fileURL = ModelManager.shared.modelURL(for: itemID)
        
        // 如果已存在，先删除旧的
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try? FileManager.default.removeItem(at: fileURL)
        }
        
        let newSession = ObjectCaptureSession()
        
        var configuration = ObjectCaptureSession.Configuration()
        configuration.checkpointDirectory = FileManager.default.temporaryDirectory.appendingPathComponent("Checkpoints/\(itemID.uuidString)")
        configuration.isOverCaptureEnabled = true
        
        newSession.start(imagesDirectory: FileManager.default.temporaryDirectory.appendingPathComponent("Images/\(itemID.uuidString)"),
                         configuration: configuration)
        
        self.session = newSession
        
        // 监听状态 (简略版，实际应更细致处理)
        Task {
            for await state in newSession.stateUpdates {
                switch state {
                case .completed:
                    // 移动最终模型到目标位置 (ObjectCaptureSession 自动保存到 output?)
                    // 注意：ObjectCaptureView 通常会自动处理并保存模型
                    // 这里我们需要在 finish 时指定 output
                    await finishSession(newSession)
                case .failed(let error):
                    await MainActor.run {
                        errorMessage = error.localizedDescription
                        showError = true
                    }
                default:
                    break
                }
            }
        }
    }
    
    @available(iOS 17.0, *)
    private func finishSession(_ session: ObjectCaptureSession) async {
        let outputURL = ModelManager.shared.modelURL(for: itemID)
        do {
            // 这里通常在 UI 流程结束后，系统会调用 finish
            // 或者我们需要手动调用
             try await session.finish(outputURL: outputURL)
             await MainActor.run {
                 onCaptureComplete()
                 isPresented = false
             }
        } catch {
             await MainActor.run {
                 errorMessage = "保存模型失败: \(error.localizedDescription)"
                 showError = true
             }
        }
    }
}
#else
// For macOS or older iOS SDKs
struct ObjectCaptureContainer: View {
    @Binding var isPresented: Bool
    let itemID: UUID
    var onCaptureComplete: () -> Void
    
    var body: some View {
        VStack {
            Text("此平台不支持 3D 扫描")
            Button("关闭") { isPresented = false }
        }
    }
}
#endif
